// Phase 2 — file âm thanh và cấu hình âm thanh nền tảng.
// Yêu cầu: FR-012 AC3–AC5 (độ dài file), AC6 (tôn trọng nút im lặng iOS),
// AC8 (CC0, ghi nguồn và giấy phép).
// Phần cảm nhận (vui/buồn/trung tính), độ trễ ≤ 100 ms và gạt nút im lặng
// trên máy thật là kiểm tra tay (NFR-008).

import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import '../helpers/ui_hooks_p2.dart';

/// Thông tin đọc từ header WAV (RIFF) bằng Dart thuần.
class WavInfo {
  WavInfo(this.audioFormat, this.channels, this.byteRate, this.dataBytes);
  final int audioFormat; // 1 = PCM
  final int channels;
  final int byteRate;
  final int dataBytes;
  double get seconds => dataBytes / byteRate;
}

WavInfo readWav(String path) {
  final bytes = File(path).readAsBytesSync();
  final d = ByteData.sublistView(bytes);
  String tag(int o) => String.fromCharCodes(bytes.sublist(o, o + 4));
  expect(bytes.length, greaterThan(44), reason: '$path quá ngắn');
  expect(tag(0), 'RIFF', reason: '$path không phải RIFF');
  expect(tag(8), 'WAVE', reason: '$path không phải WAVE');
  int? format, channels, byteRate, dataBytes;
  var o = 12;
  while (o + 8 <= bytes.length) {
    final id = tag(o);
    final size = d.getUint32(o + 4, Endian.little);
    if (id == 'fmt ') {
      format = d.getUint16(o + 8, Endian.little);
      channels = d.getUint16(o + 10, Endian.little);
      byteRate = d.getUint32(o + 16, Endian.little);
    } else if (id == 'data') {
      dataBytes = size;
    }
    o += 8 + size + (size.isOdd ? 1 : 0);
  }
  expect(format, isNotNull, reason: '$path thiếu chunk fmt');
  expect(dataBytes, isNotNull, reason: '$path thiếu chunk data');
  expect(byteRate, greaterThan(0));
  return WavInfo(format!, channels!, byteRate!, dataBytes!);
}

String _path(String name) => '$kSoundDir/$name';

void main() {
  group('FR-012 AC3–AC5 — file âm thanh có và đúng định dạng', () {
    test('test_FR_012_AC3_du_4_file_wav_PCM', () {
      for (final f in kSoundFiles) {
        expect(File(_path(f)).existsSync(), isTrue, reason: 'thiếu $f');
        final w = readWav(_path(f));
        expect(w.audioFormat, 1, reason: '$f phải là WAV PCM');
        expect(w.channels, inInclusiveRange(1, 2), reason: f);
        expect(w.seconds, greaterThan(0), reason: '$f rỗng');
      }
    });

    test('test_FR_012_AC3_file_duoc_khai_bao_trong_pubspec_assets', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final declaresDir = RegExp(
        r'^\s*-\s*assets/sounds/\s*$',
        multiLine: true,
      ).hasMatch(pubspec);
      final declaresAll = kSoundFiles.every(
        (f) => RegExp(
          '^\\s*-\\s*assets/sounds/${RegExp.escape(f)}\\s*\$',
          multiLine: true,
        ).hasMatch(pubspec),
      );
      expect(
        declaresDir || declaresAll,
        isTrue,
        reason: 'pubspec.yaml phải khai báo assets/sounds/ (hoặc cả 4 file)',
      );
    });
  });

  group('FR-012 AC3, AC4 — thắng/thua dài 1–2 giây', () {
    test('test_FR_012_AC3_file_win_dai_1_den_2_giay', () {
      expect(readWav(_path('win.wav')).seconds, inInclusiveRange(1.0, 2.0));
    });

    test('test_FR_012_AC4_file_lose_dai_1_den_2_giay', () {
      expect(readWav(_path('lose.wav')).seconds, inInclusiveRange(1.0, 2.0));
    });

    test('test_FR_012_AC4_file_lose_khac_file_win', () {
      expect(
        File(_path('lose.wav')).readAsBytesSync(),
        isNot(equals(File(_path('win.wav')).readAsBytesSync())),
      );
    });
  });

  group('FR-012 AC5 — hòa dài 0,8–1,2 giây, khác thắng và thua', () {
    test('test_FR_012_AC5_file_draw_dai_0_8_den_1_2_giay', () {
      expect(readWav(_path('draw.wav')).seconds, inInclusiveRange(0.8, 1.2));
    });

    test('test_FR_012_AC5_file_draw_khac_file_win_va_lose', () {
      final draw = File(_path('draw.wav')).readAsBytesSync();
      expect(draw, isNot(equals(File(_path('win.wav')).readAsBytesSync())));
      expect(draw, isNot(equals(File(_path('lose.wav')).readAsBytesSync())));
    });
  });

  group('FR-012 AC6 — tôn trọng nút im lặng', () {
    test('test_FR_012_AC6_ios_dung_category_ambient', () {
      final ctx = audioContextForPlatform();
      expect(ctx.iOS.category, AVAudioSessionCategory.ambient);
    });

    test('test_FR_012_AC6_android_khong_ep_phat_qua_loa_ngoai', () {
      final ctx = audioContextForPlatform();
      expect(
        ctx.android.isSpeakerphoneOn,
        isFalse,
        reason: 'không ép bật loa ngoài, theo âm lượng của máy',
      );
    });
  });

  group('FR-012 AC8 — giấy phép và nguồn', () {
    test('test_FR_012_AC8_co_CREDITS_ghi_nguon_va_CC0_cho_tung_file', () {
      final credits = File(kSoundCredits);
      expect(credits.existsSync(), isTrue, reason: 'thiếu $kSoundCredits');
      final text = credits.readAsStringSync();
      for (final f in kSoundFiles) {
        // Mỗi file có một dòng (hoặc đoạn) riêng nêu tên file, giấy phép CC0
        // (hoặc tương đương) và đường dẫn nguồn.
        final para = text
            .split(RegExp(r'\n\s*\n|\n(?=\s*[-*|#])'))
            .where((p) => p.contains(f))
            .join('\n');
        expect(para, isNotEmpty, reason: 'CREDITS.md không nhắc tới $f');
        expect(
          para,
          matches(RegExp(r'CC0|Public Domain', caseSensitive: false)),
          reason: '$f: thiếu giấy phép CC0 / tương đương',
        );
        expect(
          para,
          matches(RegExp(r'https?://')),
          reason: '$f: thiếu đường dẫn nguồn',
        );
      }
    });
  });
}
