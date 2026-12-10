// Phase 5 — kiểm tra tên hiển thị và mã phòng phía app (Dart thuần).
// Yêu cầu: FR-008 AC6 (mã phòng), AC8 (tên hiển thị), NFR-007.
// Dữ liệu: test/fixtures/input_cases.json (contracts/test-fixtures.md §3),
// dùng chung với test máy chủ (test/server/rooms_server_test.dart).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/online/online.dart';
import 'package:tic_tac_toe/modules/settings/settings.dart';

Map<String, dynamic> _load() =>
    jsonDecode(File('test/fixtures/input_cases.json').readAsStringSync())
        as Map<String, dynamic>;

final _data = _load();
final _names = (_data['names'] as List).cast<Map<String, dynamic>>();
final _codes = (_data['codes'] as List).cast<Map<String, dynamic>>();

NameError? _expectedNameError(String e) => switch (e) {
  'ok' => null,
  'empty' => NameError.empty,
  'tooLong' => NameError.tooLong,
  _ => throw ArgumentError(e),
};

void main() {
  group('Bộ dữ liệu input_cases.json đủ ca tối thiểu', () {
    test('test_FR_008_AC8_bo_du_lieu_ten_du_ca_toi_thieu', () {
      final ids = _names.map((n) => n['id']).toSet();
      expect(ids.length, _names.length, reason: 'id phải duy nhất');
      for (final id in [
        'empty',
        'spaces_only',
        'trim_both',
        'ascii_20',
        'ascii_21',
        'vi_nfc_x20',
        'vi_nfd_x20',
        'emoji_single',
        'emoji_zwj_family_x20',
        'emoji_skin_tone_x20',
        'flag_x20',
      ]) {
        expect(ids, contains(id));
      }
    });

    test('test_FR_008_AC6_bo_du_lieu_ma_du_ca_toi_thieu', () {
      final ids = _codes.map((c) => c['id']).toSet();
      expect(ids.length, _codes.length, reason: 'id phải duy nhất');
      for (final id in [
        'lower',
        'spaces',
        'hyphen',
        'has_zero',
        'has_letter_O',
        'has_one',
        'has_letter_I',
        'has_symbol',
        'len_5',
        'len_7',
      ]) {
        expect(ids, contains(id));
      }
    });
  });

  group('FR-008 AC8 — validateDisplayName / displayNameLength theo bộ dữ liệu', () {
    for (final c in _names) {
      final id = c['id'] as String;
      final raw = c['raw'] as String;
      final expectStr = c['expect'] as String;
      test('test_FR_008_AC8_ten_${id}_la_$expectStr', () {
        expect(validateDisplayName(raw), _expectedNameError(expectStr));
        if (expectStr == 'ok') {
          final trimmed = c['trimmed'] as String;
          expect(raw.trim(), trimmed, reason: 'dữ liệu: cắt 2 đầu');
          expect(displayNameLength(trimmed), c['length'] as int);
        }
      });
    }
  });

  group('FR-008 AC8 — quy tắc tên', () {
    test('test_FR_008_AC8_ten_cat_dau_cach_2_dau_truoc_khi_dem', () {
      expect(validateDisplayName('  ${'a' * 20}  '), isNull);
      expect(validateDisplayName('  ${'a' * 21}  '), NameError.tooLong);
      expect(validateDisplayName('\t\n '), NameError.empty);
    });

    test('test_FR_008_AC8_mot_emoji_la_1_ky_tu', () {
      expect(displayNameLength('😀'), 1);
      expect(displayNameLength('👨‍👩‍👧'), 1);
      expect(displayNameLength('👍🏽'), 1);
      expect(displayNameLength('🇻🇳'), 1);
      expect(displayNameLength('🇻🇳🇯🇵'), 2);
    });

    test('test_FR_008_AC8_chu_co_dau_dung_san_va_to_hop_dem_bang_nhau', () {
      const nfc = 'Ánh';
      const nfd = 'Ánh';
      expect(displayNameLength(nfc), 3);
      expect(displayNameLength(nfd), 3);
    });

    test('test_FR_008_AC8_ten_dung_20_ky_tu_hop_le_21_khong', () {
      expect(validateDisplayName('x' * 20), isNull);
      expect(validateDisplayName('x' * 21), NameError.tooLong);
      expect(validateDisplayName('🇻🇳' * 20), isNull);
      expect(validateDisplayName('🇻🇳' * 21), NameError.tooLong);
    });
  });

  group('FR-008 AC6 — normalizeRoomCode / isValidRoomCode theo bộ dữ liệu', () {
    for (final c in _codes) {
      final id = c['id'] as String;
      final raw = c['raw'] as String;
      final normalized = c['normalized'] as String;
      final ok = c['expect'] == 'ok';
      test('test_FR_008_AC6_ma_${id}_la_${c['expect']}', () {
        expect(normalizeRoomCode(raw), normalized);
        expect(isValidRoomCode(normalizeRoomCode(raw)), ok);
      });
    }
  });

  group('FR-008 AC6 — quy tắc mã', () {
    test('test_FR_008_AC6_chi_bo_dau_cach_va_gach_noi_khong_bo_ky_tu_khac', () {
      expect(normalizeRoomCode('k7m-2qx'), 'K7M2QX');
      expect(normalizeRoomCode('K7M2Q!'), 'K7M2Q!');
      expect(normalizeRoomCode('a b-c'), 'ABC');
      expect(normalizeRoomCode('K7M_2QX'), 'K7M_2QX');
    });

    test('test_FR_008_AC6_moi_ky_tu_cua_bang_32_ky_tu_deu_hop_le', () {
      const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      expect(alphabet.length, 32);
      for (var i = 0; i < alphabet.length; i++) {
        final code = alphabet[i] * 6;
        expect(isValidRoomCode(code), isTrue, reason: code);
      }
    });

    test('test_FR_008_AC6_ky_tu_bi_loai_0_O_1_I_deu_khong_hop_le', () {
      for (final ch in ['0', 'O', '1', 'I']) {
        expect(isValidRoomCode('K7M2Q$ch'), isFalse, reason: ch);
        expect(isValidRoomCode('${ch}7M2QX'), isFalse, reason: ch);
      }
    });

    test('test_FR_008_AC6_isValidRoomCode_khong_tu_chuan_hoa', () {
      expect(isValidRoomCode('k7m2qx'), isFalse);
      expect(isValidRoomCode('K7M-2QX'), isFalse);
      expect(isValidRoomCode(' K7M2QX'), isFalse);
    });
  });
}
