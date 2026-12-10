create extension if not exists pg_cron;

create function public.cleanup_stale_rooms() returns int
language plpgsql security definer
set search_path = ''
as $$
declare rid uuid; n int := 0;
begin
  for rid in select distinct room_id from public.player_presence
             where now() - last_seen_at > public.t_leave() loop
    perform 1 from public.rooms where id = rid for update;
    n := n + public.expire_stale_players(rid);
  end loop;
  return n;
end $$;

revoke execute on function public.cleanup_stale_rooms() from public, anon, authenticated;
grant execute on function public.cleanup_stale_rooms() to service_role;

select cron.schedule('ttt-cleanup-stale-rooms', '* * * * *',
  $$select public.cleanup_stale_rooms()$$);
select cron.schedule('ttt-purge-cron-history', '0 3 * * *',
  $$delete from cron.job_run_details where end_time < now() - interval '1 day'$$);
