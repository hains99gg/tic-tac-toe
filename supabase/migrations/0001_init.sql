-- Phase 5 — schema online (data-model.md §2, contracts/online-rpc.md).
create extension if not exists pgcrypto;

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  board_type text not null check (board_type in ('classic3x3','infinite')),
  status text not null default 'waiting' check (status in ('waiting','playing','finished')),
  host_id uuid,
  host_name text not null check (char_length(host_name) between 1 and 200),
  guest_id uuid,
  guest_name text check (guest_name is null or char_length(guest_name) between 1 and 200),
  x_player uuid not null,
  game_no int not null default 1,
  next_turn text not null default 'X' check (next_turn in ('X','O')),
  move_count int not null default 0,
  last_move jsonb,
  result text check (result in ('X','O','draw')),
  end_reason text check (end_reason in ('line','draw','resign','leave')),
  win_line jsonb,
  rematch_host boolean not null default false,
  rematch_guest boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (guest_id is null or host_id is null or guest_id <> host_id),
  check (host_id is not null or guest_id is not null)
);
create index rooms_host_idx on public.rooms (host_id);
create index rooms_guest_idx on public.rooms (guest_id);

create table public.moves (
  room_id uuid not null references public.rooms(id) on delete cascade,
  game_no int not null,
  seq int not null check (seq >= 1),
  x int not null check (x between -10000 and 10000),
  y int not null check (y between -10000 and 10000),
  mark text not null check (mark in ('X','O')),
  created_at timestamptz not null default now(),
  primary key (room_id, game_no, seq),
  unique (room_id, game_no, x, y)
);

create table public.player_presence (
  user_id uuid primary key,
  room_id uuid not null references public.rooms(id) on delete cascade,
  last_seen_at timestamptz not null default now()
);
create index player_presence_room_idx on public.player_presence (room_id);
create index player_presence_seen_idx on public.player_presence (last_seen_at);

alter table public.rooms enable row level security;
alter table public.moves enable row level security;
alter table public.player_presence enable row level security;

create policy rooms_select_players on public.rooms
  for select to authenticated
  using ((select auth.uid()) in (host_id, guest_id));

create policy moves_select_players on public.moves
  for select to authenticated
  using (exists (
    select 1 from public.rooms r
    where r.id = room_id and (select auth.uid()) in (r.host_id, r.guest_id)
  ));

revoke insert, update, delete, truncate, references, trigger on public.player_presence from anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on public.rooms, public.moves from anon, authenticated;

-- Hằng số (realtime.md §3.1)
create function public.t_off() returns interval language sql immutable
  set search_path = '' as $$ select interval '9 seconds' $$;
create function public.t_leave() returns interval language sql immutable
  set search_path = '' as $$ select interval '64 seconds' $$;

create function public.display_name_length(p text) returns int
language plpgsql immutable
set search_path = ''
as $$
declare
  n int := 0;
  i int;
  c int;
  after_zwj boolean := false;
  ri_open boolean := false;
begin
  if p is null then return 0; end if;
  for i in 1 .. char_length(p) loop
    c := ascii(substr(p, i, 1));
    if c = 8205 then after_zwj := true; continue; end if;
    if after_zwj then after_zwj := false; continue; end if;
    if c between 768 and 879 or c between 65024 and 65039
       or c between 127995 and 127999 or c between 917536 and 917631 then
      continue;
    end if;
    if c between 127462 and 127487 then
      if ri_open then ri_open := false; continue; end if;
      ri_open := true; n := n + 1; continue;
    end if;
    ri_open := false;
    n := n + 1;
  end loop;
  return n;
end $$;

create function public.normalize_room_code(p text) returns text
language sql immutable
set search_path = ''
as $$ select upper(replace(replace(coalesce(p, ''), ' ', ''), '-', '')) $$;

create function public._room_json(r public.rooms) returns jsonb
language sql stable
set search_path = ''
as $$
  select jsonb_build_object(
    'id', r.id, 'code', r.code, 'board_type', r.board_type, 'status', r.status,
    'host_id', r.host_id, 'host_name', r.host_name,
    'guest_id', r.guest_id, 'guest_name', r.guest_name,
    'x_player', r.x_player, 'game_no', r.game_no, 'next_turn', r.next_turn,
    'move_count', r.move_count, 'last_move', r.last_move, 'result', r.result,
    'end_reason', r.end_reason, 'win_line', r.win_line,
    'rematch_host', r.rematch_host, 'rematch_guest', r.rematch_guest)
$$;

create function public._clean_name(p text) returns text
language plpgsql immutable
set search_path = ''
as $$
declare v text := regexp_replace(coalesce(p, ''), '^\s+|\s+$', '', 'g');
begin
  if public.display_name_length(v) not between 1 and 20 then
    raise exception 'INVALID_NAME' using errcode = 'P0001';
  end if;
  return v;
end $$;

create function public.remove_player(p_room_id uuid, p_user uuid) returns void
language plpgsql security definer
set search_path = ''
as $$
declare r public.rooms;
begin
  select * into r from public.rooms where id = p_room_id for update;
  if not found or p_user is null or p_user not in (coalesce(r.host_id, '00000000-0000-0000-0000-000000000000'::uuid),
                                                   coalesce(r.guest_id, '00000000-0000-0000-0000-000000000000'::uuid)) then
    return;
  end if;
  delete from public.player_presence where user_id = p_user;
  if (p_user = r.host_id and r.guest_id is null) or (p_user = r.guest_id and r.host_id is null) then
    delete from public.rooms where id = p_room_id;
    return;
  end if;
  update public.rooms set
    status = case when status = 'playing' then 'finished' else status end,
    result = case when status = 'playing'
                  then case when x_player = p_user then 'O' else 'X' end else result end,
    end_reason = case when status = 'playing' then 'leave' else end_reason end,
    host_id = case when host_id = p_user then null else host_id end,
    guest_id = case when guest_id = p_user then null else guest_id end,
    rematch_host = false, rematch_guest = false,
    updated_at = now()
  where id = p_room_id;
end $$;

create function public.expire_stale_players(p_room_id uuid) returns int
language plpgsql security definer
set search_path = ''
as $$
declare
  stale uuid[];
  n int;
begin
  select array_agg(user_id) into stale from public.player_presence
   where room_id = p_room_id and now() - last_seen_at > public.t_leave();
  n := coalesce(array_length(stale, 1), 0);
  if n = 0 then return 0; end if;
  if n >= (select count(*) from public.player_presence where room_id = p_room_id) then
    delete from public.rooms where id = p_room_id;
    return n;
  end if;
  perform public.remove_player(p_room_id, stale[1]);
  return n;
end $$;

-- Bước chung §0: khoá phòng, hết hạn lười, cập nhật last_seen_at.
create function public._enter_room(p_room_id uuid) returns public.rooms
language plpgsql
set search_path = ''
as $$
declare r public.rooms; me uuid := auth.uid();
begin
  if me is null then raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001'; end if;
  perform 1 from public.rooms where id = p_room_id for update;
  if not found then raise exception 'ROOM_NOT_FOUND' using errcode = 'P0001'; end if;
  perform public.expire_stale_players(p_room_id);
  select * into r from public.rooms where id = p_room_id;
  if not found then raise exception 'ROOM_NOT_FOUND' using errcode = 'P0001'; end if;
  update public.player_presence set last_seen_at = now()
   where user_id = me and room_id = p_room_id;
  return r;
end $$;

create function public._check_not_in_room() returns void
language plpgsql
set search_path = ''
as $$
declare me uuid := auth.uid(); rid uuid;
begin
  select room_id into rid from public.player_presence where user_id = me;
  if rid is null then return; end if;
  perform 1 from public.rooms where id = rid for update;
  perform public.expire_stale_players(rid);
  if exists (select 1 from public.player_presence where user_id = me) then
    raise exception 'ALREADY_IN_ROOM' using errcode = 'P0001';
  end if;
end $$;

create function public._rpc_create_room(p_board_type text, p_name text) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  v_name text;
  v_code text;
  r public.rooms;
  i int;
  alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if me is null then raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001'; end if;
  v_name := public._clean_name(p_name);
  if p_board_type is null or p_board_type not in ('classic3x3','infinite') then
    raise exception 'INVALID_BOARD_TYPE' using errcode = 'P0001';
  end if;
  perform public._check_not_in_room();
  for i in 1 .. 5 loop
    select string_agg(substr(alphabet, 1 + (get_byte(b, k) % 32), 1), '' order by k)
      into v_code
      from (select extensions.gen_random_bytes(6) as b) s, generate_series(0, 5) k;
    begin
      insert into public.rooms (code, board_type, host_id, host_name, x_player)
      values (v_code, p_board_type, me, v_name, me) returning * into r;
      exit;
    exception when unique_violation then
      if i = 5 then raise exception 'CODE_GENERATION_FAILED' using errcode = 'P0001'; end if;
    end;
  end loop;
  begin
    insert into public.player_presence (user_id, room_id) values (me, r.id);
  exception when unique_violation then
    raise exception 'ALREADY_IN_ROOM' using errcode = 'P0001';
  end;
  return public._room_json(r);
end $$;

create function public._rpc_join_room(p_code text, p_name text) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  v_code text := public.normalize_room_code(p_code);
  v_name text;
  rid uuid;
  r public.rooms;
begin
  if me is null then raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001'; end if;
  if v_code !~ '^[A-HJ-NP-Z2-9]{6}$' then
    raise exception 'INVALID_CODE' using errcode = 'P0001';
  end if;
  v_name := public._clean_name(p_name);
  perform public._check_not_in_room();
  select id into rid from public.rooms where code = v_code for update;
  if rid is null then raise exception 'ROOM_NOT_FOUND' using errcode = 'P0001'; end if;
  r := public._enter_room(rid);
  if r.status = 'finished' then raise exception 'ROOM_FINISHED' using errcode = 'P0001'; end if;
  if r.guest_id is not null then raise exception 'ROOM_FULL' using errcode = 'P0001'; end if;
  begin
    insert into public.player_presence (user_id, room_id) values (me, rid);
  exception when unique_violation then
    raise exception 'ALREADY_IN_ROOM' using errcode = 'P0001';
  end;
  update public.rooms set guest_id = me, guest_name = v_name, status = 'playing',
         updated_at = now()
   where id = rid returning * into r;
  return public._room_json(r);
end $$;

create function public._is_player(r public.rooms) returns boolean
language sql stable
set search_path = ''
as $$ select coalesce(auth.uid() = r.host_id, false) or coalesce(auth.uid() = r.guest_id, false) $$;

create function public._rpc_make_move(p_room_id uuid, p_x int, p_y int, p_expected_seq int)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  r public.rooms;
  my_mark text;
  prev public.moves;
  need int;
  dirs int[][] := array[[1,0],[0,1],[1,1],[1,-1]];
  d int;
  cnt int;
  k int;
  line jsonb;
  best jsonb;
  pts jsonb;
begin
  r := public._enter_room(p_room_id);
  if not public._is_player(r) then raise exception 'NOT_A_PLAYER' using errcode = 'P0001'; end if;
  my_mark := case when r.x_player = me then 'X' else 'O' end;
  select * into prev from public.moves
   where room_id = r.id and game_no = r.game_no and seq = p_expected_seq;
  if found and prev.x = p_x and prev.y = p_y and prev.mark = my_mark then
    return public._room_json(r);
  end if;
  if r.status <> 'playing' then raise exception 'GAME_NOT_PLAYING' using errcode = 'P0001'; end if;
  if my_mark <> r.next_turn then raise exception 'NOT_YOUR_TURN' using errcode = 'P0001'; end if;
  if p_expected_seq is distinct from r.move_count + 1 then
    raise exception 'STALE_STATE' using errcode = 'P0001';
  end if;
  if p_x is null or p_y is null
     or (r.board_type = 'classic3x3' and (p_x not between 0 and 2 or p_y not between 0 and 2))
     or (p_x not between -10000 and 10000 or p_y not between -10000 and 10000) then
    raise exception 'OUT_OF_BOUNDS' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.moves where room_id = r.id and game_no = r.game_no
             and x = p_x and y = p_y) then
    raise exception 'CELL_OCCUPIED' using errcode = 'P0001';
  end if;
  insert into public.moves (room_id, game_no, seq, x, y, mark)
  values (r.id, r.game_no, p_expected_seq, p_x, p_y, my_mark);

  need := case when r.board_type = 'classic3x3' then 3 else 5 end;
  best := null;
  for d in 1 .. 4 loop
    pts := jsonb_build_array(jsonb_build_array(p_x, p_y));
    cnt := 1;
    k := 1;
    while exists (select 1 from public.moves where room_id = r.id and game_no = r.game_no
                  and mark = my_mark and x = p_x + k * dirs[d][1] and y = p_y + k * dirs[d][2]) loop
      pts := pts || jsonb_build_array(jsonb_build_array(p_x + k * dirs[d][1], p_y + k * dirs[d][2]));
      cnt := cnt + 1; k := k + 1;
    end loop;
    k := 1;
    while exists (select 1 from public.moves where room_id = r.id and game_no = r.game_no
                  and mark = my_mark and x = p_x - k * dirs[d][1] and y = p_y - k * dirs[d][2]) loop
      pts := jsonb_build_array(jsonb_build_array(p_x - k * dirs[d][1], p_y - k * dirs[d][2])) || pts;
      cnt := cnt + 1; k := k + 1;
    end loop;
    if cnt >= need and best is null then best := pts; end if;
  end loop;

  update public.rooms set
    move_count = move_count + 1,
    last_move = jsonb_build_object('seq', p_expected_seq, 'x', p_x, 'y', p_y, 'mark', my_mark),
    next_turn = case when my_mark = 'X' then 'O' else 'X' end,
    status = case when best is not null
                  or (board_type = 'classic3x3' and move_count + 1 >= 9) then 'finished' else status end,
    result = case when best is not null then my_mark
                  when board_type = 'classic3x3' and move_count + 1 >= 9 then 'draw' else null end,
    end_reason = case when best is not null then 'line'
                  when board_type = 'classic3x3' and move_count + 1 >= 9 then 'draw' else null end,
    win_line = best,
    updated_at = now()
  where id = r.id returning * into r;
  return public._room_json(r);
end $$;

create function public._rpc_resign(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare r public.rooms; me uuid := auth.uid();
begin
  r := public._enter_room(p_room_id);
  if not public._is_player(r) then raise exception 'NOT_A_PLAYER' using errcode = 'P0001'; end if;
  if r.status <> 'playing' then raise exception 'GAME_NOT_PLAYING' using errcode = 'P0001'; end if;
  update public.rooms set status = 'finished',
    result = case when x_player = me then 'O' else 'X' end,
    end_reason = 'resign', updated_at = now()
  where id = r.id returning * into r;
  return public._room_json(r);
end $$;

create function public._rpc_request_rematch(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare r public.rooms; me uuid := auth.uid(); new_x uuid;
begin
  r := public._enter_room(p_room_id);
  if not public._is_player(r) then raise exception 'NOT_A_PLAYER' using errcode = 'P0001'; end if;
  if r.status <> 'finished' then raise exception 'GAME_NOT_FINISHED' using errcode = 'P0001'; end if;
  if r.host_id is null or r.guest_id is null then
    raise exception 'OPPONENT_LEFT' using errcode = 'P0001';
  end if;
  update public.rooms set
    rematch_host = rematch_host or me = host_id,
    rematch_guest = rematch_guest or me = guest_id,
    updated_at = now()
  where id = r.id returning * into r;
  if r.rematch_host and r.rematch_guest then
    new_x := case
      when r.result = 'X' then case when r.x_player = r.host_id then r.guest_id else r.host_id end
      when r.result = 'O' then r.x_player
      else case when r.x_player = r.host_id then r.guest_id else r.host_id end
    end;
    delete from public.moves where room_id = r.id;
    update public.rooms set game_no = game_no + 1, x_player = new_x, next_turn = 'X',
      move_count = 0, last_move = null, result = null, end_reason = null, win_line = null,
      rematch_host = false, rematch_guest = false, status = 'playing', updated_at = now()
    where id = r.id returning * into r;
  end if;
  return public._room_json(r);
end $$;

create function public.leave_room(p_room_id uuid) returns void
language plpgsql security definer
set search_path = ''
as $$
declare r public.rooms;
begin
  if auth.uid() is null then raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001'; end if;
  perform 1 from public.rooms where id = p_room_id for update;
  if not found then return; end if;
  perform public.expire_stale_players(p_room_id);
  select * into r from public.rooms where id = p_room_id;
  if not found or not public._is_player(r) then return; end if;
  perform public.remove_player(p_room_id, auth.uid());
end $$;

create function public._rpc_heartbeat(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare r public.rooms; me uuid := auth.uid(); opp uuid; seen timestamptz;
begin
  r := public._enter_room(p_room_id);
  if not public._is_player(r) then raise exception 'NOT_A_PLAYER' using errcode = 'P0001'; end if;
  opp := case when r.host_id = me then r.guest_id else r.host_id end;
  if opp is not null then
    select last_seen_at into seen from public.player_presence where user_id = opp;
  end if;
  return jsonb_build_object(
    'status', r.status, 'game_no', r.game_no, 'move_count', r.move_count,
    'opponent_in_room', opp is not null,
    'opponent_online', opp is not null and seen is not null and now() - seen <= public.t_off());
end $$;

-- Lỗi nghiệp vụ trả về HTTP 400 mà KHÔNG rollback (PostgREST: response.status),
-- để việc hết hạn lười (§0) đã ghi vẫn được giữ khi RPC báo lỗi, ví dụ
-- join_room xoá phòng của chủ phòng đã im 65 s rồi trả ROOM_NOT_FOUND.
-- PostgrestException.message phía client = mã lỗi, như khi `raise exception`.
create function public._err(p_code text) returns jsonb
language plpgsql
set search_path = ''
as $$
begin
  perform set_config('response.status', '400', true);
  return jsonb_build_object('code', 'P0001', 'message', p_code,
                            'details', null, 'hint', null);
end $$;

-- Bước §0 tách riêng, chạy ngoài khối bắt lỗi nên luôn được commit:
-- hết hạn phòng hiện tại của người gọi và phòng đích (theo id hoặc mã).
create function public._pre_expire(p_room_id uuid, p_code text) returns void
language plpgsql
set search_path = ''
as $$
declare me uuid := auth.uid(); rid uuid; target uuid := p_room_id;
begin
  if me is not null then
    select room_id into rid from public.player_presence where user_id = me;
    if rid is not null then
      perform 1 from public.rooms where id = rid for update;
      if found then perform public.expire_stale_players(rid); end if;
    end if;
  end if;
  if p_code is not null then
    select id into target from public.rooms
     where code = public.normalize_room_code(p_code);
  end if;
  if target is not null and target is distinct from rid then
    perform 1 from public.rooms where id = target for update;
    if found then perform public.expire_stale_players(target); end if;
  end if;
end $$;

create function public.create_room(p_board_type text, p_name text) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(null, null);
  begin
    return public._rpc_create_room(p_board_type, p_name);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

create function public.join_room(p_code text, p_name text) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(null, p_code);
  begin
    return public._rpc_join_room(p_code, p_name);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

create function public.make_move(p_room_id uuid, p_x int, p_y int, p_expected_seq int)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(p_room_id, null);
  begin
    return public._rpc_make_move(p_room_id, p_x, p_y, p_expected_seq);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

create function public.resign(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(p_room_id, null);
  begin
    return public._rpc_resign(p_room_id);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

create function public.request_rematch(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(p_room_id, null);
  begin
    return public._rpc_request_rematch(p_room_id);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

create function public.heartbeat(p_room_id uuid) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
begin
  perform public._pre_expire(p_room_id, null);
  begin
    return public._rpc_heartbeat(p_room_id);
  exception when sqlstate 'P0001' then
    return public._err(sqlerrm);
  end;
end $$;

-- Quyền: client chỉ gọi 7 RPC.
revoke execute on function public.create_room(text, text) from public, anon;
revoke execute on function public.join_room(text, text) from public, anon;
revoke execute on function public.make_move(uuid, int, int, int) from public, anon;
revoke execute on function public.resign(uuid) from public, anon;
revoke execute on function public.request_rematch(uuid) from public, anon;
revoke execute on function public.leave_room(uuid) from public, anon;
revoke execute on function public.heartbeat(uuid) from public, anon;
grant execute on function public.create_room(text, text) to authenticated;
grant execute on function public.join_room(text, text) to authenticated;
grant execute on function public.make_move(uuid, int, int, int) to authenticated;
grant execute on function public.resign(uuid) to authenticated;
grant execute on function public.request_rematch(uuid) to authenticated;
grant execute on function public.leave_room(uuid) to authenticated;
grant execute on function public.heartbeat(uuid) to authenticated;

revoke execute on function public.expire_stale_players(uuid) from public, anon, authenticated;
revoke execute on function public.remove_player(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.normalize_room_code(text) from public, anon, authenticated;
revoke execute on function public.display_name_length(text) from public, anon, authenticated;
revoke execute on function public._room_json(public.rooms) from public, anon, authenticated;
revoke execute on function public._clean_name(text) from public, anon, authenticated;
revoke execute on function public._enter_room(uuid) from public, anon, authenticated;
revoke execute on function public._check_not_in_room() from public, anon, authenticated;
revoke execute on function public._is_player(public.rooms) from public, anon, authenticated;
revoke execute on function public.t_off() from public, anon, authenticated;
revoke execute on function public.t_leave() from public, anon, authenticated;

revoke execute on function public._rpc_create_room(text, text) from public, anon, authenticated;
revoke execute on function public._rpc_join_room(text, text) from public, anon, authenticated;
revoke execute on function public._rpc_make_move(uuid, int, int, int) from public, anon, authenticated;
revoke execute on function public._rpc_resign(uuid) from public, anon, authenticated;
revoke execute on function public._rpc_request_rematch(uuid) from public, anon, authenticated;
revoke execute on function public._rpc_heartbeat(uuid) from public, anon, authenticated;
revoke execute on function public._err(text) from public, anon, authenticated;
revoke execute on function public._pre_expire(uuid, text) from public, anon, authenticated;

alter publication supabase_realtime add table public.rooms;
