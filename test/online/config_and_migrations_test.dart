// Phase 5 — cấu hình backend không có secret trong repo, và file migration
// đúng quyền (đọc file dạng văn bản, chạy được trong CI không cần Supabase).
// Yêu cầu: NFR-004 (không commit secret, cấu hình từ file môi trường),
// FR-009 AC2 + NFR-007 (client không ghi thẳng vào bảng: RLS chỉ `select`,
// chỉ RPC `security definer`; data-model.md §2.6), FR-010 AC5–AC6 (cron dọn
// phòng, realtime.md §3.1), FR-009 AC1 (bảng `rooms` trong publication
// realtime, realtime.md §1).
// Phần hành vi thật của SQL được test ở test/server/ (tag `server`).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) {
  final f = File(path);
  expect(f.existsSync(), isTrue, reason: 'thiếu file $path');
  return f.readAsStringSync();
}

/// Mọi file `.dart` trong [dir].
Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

/// Bỏ chú thích SQL (`-- …` và `/* … */`), viết thường.
String _sql(String path) => _read(path)
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), ' ')
    .replaceAll(RegExp(r'--[^\n]*'), ' ')
    .toLowerCase();

const _clientRpcs = [
  'create_room',
  'join_room',
  'make_move',
  'resign',
  'request_rematch',
  'leave_room',
  'heartbeat',
];

const _internalFns = [
  'expire_stale_players',
  'remove_player',
  'normalize_room_code',
  'display_name_length',
];

/// Phần đầu khai báo hàm [name] (từ `create … function` tới thân `$…$`).
String? _fnHeader(String sql, String name) {
  final m = RegExp(
    'create\\s+(or\\s+replace\\s+)?function\\s+(public\\.)?"?$name"?\\s*\\('
    r'(.*?)\$[a-z_]*\$',
    dotAll: true,
  ).firstMatch(sql);
  return m?.group(0);
}

/// Có câu `grant execute on function <name>` cho [role].
bool _granted(String sql, String name, String role) => RegExp(
  'grant\\s+execute\\s+on\\s+function\\s+(public\\.)?"?$name"?\\b[^;]*'
  '\\bto\\b[^;]*\\b$role\\b',
).hasMatch(sql);

/// Có câu `revoke execute on function <name>` khỏi [role].
bool _revoked(String sql, String name, String role) => RegExp(
  'revoke\\s+(all|execute)\\s+on\\s+function\\s+(public\\.)?"?$name"?\\b'
  '[^;]*\\bfrom\\b[^;]*\\b$role\\b',
).hasMatch(sql);

void main() {
  group('NFR-004 — không commit secret, cấu hình từ file môi trường', () {
    test('test_NFR_004_gitignore_bo_qua_env_json_tru_file_mau', () {
      final lines = _read('.gitignore').split('\n').map((l) => l.trim());
      expect(lines, contains('env*.json'));
      expect(lines, contains('!env.example.json'));
    });

    test('test_NFR_004_git_khong_theo_doi_file_env_that', () {
      final r = Process.runSync('git', ['ls-files']);
      expect(r.exitCode, 0, reason: 'cần chạy trong repo git');
      final tracked = (r.stdout as String)
          .split('\n')
          .where((p) => RegExp(r'(^|/)env[^/]*\.json$').hasMatch(p))
          .toList();
      expect(tracked, ['env.example.json']);
    });

    test('test_NFR_004_file_mau_chi_co_gia_tri_gia', () {
      final m = jsonDecode(_read('env.example.json')) as Map<String, dynamic>;
      expect(m.keys.toSet(), {'SUPABASE_URL', 'SUPABASE_ANON_KEY'});
      final all = m.values.join(' ');
      expect(all, isNot(contains('eyJ')), reason: 'không có JWT thật');
      expect(all, isNot(contains('sb_')), reason: 'không có khoá thật');
      expect(m['SUPABASE_URL'], contains('your-'));
    });

    test('test_NFR_004_lib_khong_chua_url_hay_khoa_supabase', () {
      for (final f in _dartFiles('lib')) {
        final s = f.readAsStringSync();
        expect(s, isNot(matches(RegExp(r'https://[a-z0-9]{10,}\.supabase\.co'))),
            reason: f.path);
        expect(s, isNot(matches(RegExp(r'eyJ[A-Za-z0-9_-]{20,}\.'))),
            reason: f.path);
        expect(s, isNot(matches(RegExp(r'sb_(publishable|secret)_'))),
            reason: f.path);
        expect(s, isNot(contains('SERVICE_ROLE')),
            reason: 'khoá service_role không bao giờ dùng trong app');
      }
    });

    test('test_NFR_004_app_doc_cau_hinh_tu_dart_define', () {
      final online = _dartFiles('lib/modules/online')
          .map((f) => f.readAsStringSync())
          .join('\n');
      expect(online, contains("String.fromEnvironment('SUPABASE_URL')"));
      expect(online, contains("String.fromEnvironment('SUPABASE_ANON_KEY')"));
    });

    test('test_NFR_004_chi_module_online_import_supabase_flutter', () {
      final offenders = <String>[];
      var inOnline = 0;
      for (final f in _dartFiles('lib')) {
        final s = f.readAsStringSync();
        if (!s.contains('package:supabase_flutter/')) continue;
        final p = f.path.replaceAll('\\', '/');
        if (p.startsWith('lib/modules/online/')) {
          inOnline++;
        } else {
          offenders.add(p);
        }
      }
      expect(offenders, isEmpty);
      expect(inOnline, greaterThan(0),
          reason: 'module online dùng supabase_flutter (plan §3.1)');
    });
  });

  group('Migration 0001 — bảng, RLS, quyền (data-model §2)', () {
    const init = 'supabase/migrations/0001_init.sql';

    test('test_FR_009_AC2_co_du_file_migration_va_rollback', () {
      for (final p in [
        init,
        'supabase/migrations/0002_cron.sql',
        'supabase/rollback/0001_init_down.sql',
        'supabase/rollback/0002_cron_down.sql',
      ]) {
        expect(File(p).existsSync(), isTrue, reason: p);
      }
    });

    test('test_FR_009_AC2_ba_bang_deu_bat_RLS', () {
      final sql = _sql(init);
      for (final t in ['rooms', 'moves', 'player_presence']) {
        expect(
          sql,
          matches(RegExp(
            'create\\s+table\\s+(if\\s+not\\s+exists\\s+)?(public\\.)?$t\\b',
          )),
          reason: 'bảng $t',
        );
        expect(
          sql,
          matches(RegExp(
            'alter\\s+table\\s+(public\\.)?$t\\s+enable\\s+row\\s+level\\s+security',
          )),
          reason: 'RLS cho $t',
        );
      }
    });

    test('test_FR_009_AC2_chi_co_policy_select_cho_rooms_va_moves', () {
      final sql = _sql(init);
      final policies = RegExp(
        r'create\s+policy\s+.*?\bon\s+(public\.)?(\w+)\b(.*?);',
        dotAll: true,
      ).allMatches(sql).toList();
      final tables = <String>{};
      for (final p in policies) {
        final body = p.group(3)!;
        tables.add(p.group(2)!);
        expect(body, matches(RegExp(r'\bfor\s+select\b')),
            reason: 'chỉ policy select: ${p.group(0)}');
        expect(body, isNot(matches(RegExp(r'\bfor\s+(insert|update|delete|all)\b'))));
      }
      expect(tables, {'rooms', 'moves'},
          reason: 'player_presence không có policy (client không đọc được)');
    });

    test('test_FR_009_AC2_bay_RPC_security_definer_search_path_rong', () {
      final sql = _sql(init) + _sql('supabase/migrations/0002_cron.sql');
      for (final name in [..._clientRpcs, ..._internalFns,
        'cleanup_stale_rooms']) {
        final h = _fnHeader(sql, name);
        expect(h, isNotNull, reason: 'thiếu hàm $name');
        if (_clientRpcs.contains(name) || name == 'cleanup_stale_rooms') {
          expect(h, contains('security definer'), reason: name);
        }
        if (h!.contains('security definer')) {
          expect(h, matches(RegExp(r"set\s+search_path\s*(=|to)\s*''")),
              reason: name);
        }
      }
    });

    test('test_FR_009_AC2_RPC_chi_cap_cho_authenticated', () {
      final sql = _sql(init);
      for (final name in _clientRpcs) {
        expect(_granted(sql, name, 'authenticated'), isTrue, reason: name);
        expect(_revoked(sql, name, 'public'), isTrue, reason: name);
        expect(_revoked(sql, name, 'anon'), isTrue, reason: name);
        expect(_granted(sql, name, 'anon'), isFalse, reason: name);
      }
    });

    test('test_NFR_007_ham_noi_bo_khong_cap_cho_client', () {
      final sql = _sql(init) + _sql('supabase/migrations/0002_cron.sql');
      for (final name in [..._internalFns, 'cleanup_stale_rooms']) {
        for (final role in ['anon', 'authenticated']) {
          expect(_granted(sql, name, role), isFalse, reason: '$name → $role');
          expect(_revoked(sql, name, role), isTrue, reason: '$name ← $role');
        }
        expect(_revoked(sql, name, 'public'), isTrue, reason: name);
      }
    });

    test('test_FR_009_AC1_chi_rooms_trong_publication_realtime', () {
      final sql = _sql(init);
      expect(
        sql,
        matches(RegExp(
          r'alter\s+publication\s+supabase_realtime\s+add\s+table\s+(public\.)?rooms\b',
        )),
      );
      for (final t in ['moves', 'player_presence']) {
        expect(
          sql,
          isNot(matches(RegExp(
            'alter\\s+publication\\s+supabase_realtime\\s+add\\s+table[^;]*\\b$t\\b',
          ))),
          reason: '$t không phát sự kiện realtime',
        );
      }
    });

    test('test_FR_008_AC9_player_presence_khoa_chinh_user_id', () {
      final sql = _sql(init);
      final m = RegExp(
        r'create\s+table\s+(if\s+not\s+exists\s+)?(public\.)?player_presence\s*\((.*?)\)\s*;',
        dotAll: true,
      ).firstMatch(sql);
      expect(m, isNotNull);
      expect(
        m!.group(3),
        anyOf(
          matches(RegExp(r'user_id\s+uuid[^,]*primary\s+key')),
          matches(RegExp(r'primary\s+key\s*\(\s*user_id\s*\)')),
        ),
      );
    });
  });

  group('Migration 0002 — cron dọn phòng (realtime.md §3.1)', () {
    test('test_FR_010_AC6_cron_moi_phut_goi_cleanup_stale_rooms', () {
      final sql = _sql('supabase/migrations/0002_cron.sql');
      expect(sql, matches(RegExp(r'create\s+extension\s+(if\s+not\s+exists\s+)?pg_cron')));
      expect(
        sql,
        matches(RegExp(
          r"cron\.schedule\s*\([^;]*'\* \* \* \* \*'[^;]*cleanup_stale_rooms",
          dotAll: true,
        )),
      );
      expect(
        sql,
        matches(RegExp(r'cron\.schedule\s*\([^;]*job_run_details', dotAll: true)),
        reason: 'job dọn cron.job_run_details mỗi ngày',
      );
    });

    test('test_FR_010_AC5_rollback_go_job_va_xoa_bang', () {
      final down2 = _sql('supabase/rollback/0002_cron_down.sql');
      expect(down2, contains('cron.unschedule'));
      expect(down2, matches(RegExp(r'drop\s+function\s+(if\s+exists\s+)?(public\.)?cleanup_stale_rooms')));
      final down1 = _sql('supabase/rollback/0001_init_down.sql');
      for (final t in ['player_presence', 'moves', 'rooms']) {
        expect(down1, matches(RegExp('drop\\s+table\\s+(if\\s+exists\\s+)?(public\\.)?$t\\b')),
            reason: t);
      }
      expect(down1, matches(RegExp(r'alter\s+publication\s+supabase_realtime\s+drop\s+table')));
    });
  });
}
