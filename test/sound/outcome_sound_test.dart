// Phase 2 — hàm thuần `outcomeSound` cho mọi chế độ (contracts §5).
// Yêu cầu: FR-012 AC3, AC4, AC5 (phần chọn âm nào; độ dài file ở
// sound_assets_test.dart, cảm nhận là kiểm tra tay theo NFR-008).

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart'
    show Draw, EndReason, Mark, Win;
import 'package:tic_tac_toe/modules/local_play/local_play.dart' show GameMode;
import 'package:tic_tac_toe/modules/sound/sound.dart'
    show SoundEffect, outcomeSound;

Win _win(Mark m, [EndReason r = EndReason.line]) => Win(
  m,
  r == EndReason.line
      ? const [(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 0)]
      : const [],
  r,
);

void main() {
  group('FR-012 AC3 — tôi thắng thì phát win', () {
    test('test_FR_012_AC3_2_nguoi_X_thang_phat_win', () {
      expect(
        outcomeSound(result: _win(Mark.x), mode: GameMode.localTwoPlayer),
        SoundEffect.win,
      );
    });

    test('test_FR_012_AC3_2_nguoi_O_thang_cung_phat_win', () {
      expect(
        outcomeSound(result: _win(Mark.o), mode: GameMode.localTwoPlayer),
        SoundEffect.win,
      );
    });

    test('test_FR_012_AC3_dau_may_minh_thang_phat_win_ca_khi_cam_X_hoac_O', () {
      for (final me in Mark.values) {
        expect(
          outcomeSound(result: _win(me), mode: GameMode.vsAi, mySide: me),
          SoundEffect.win,
          reason: 'cầm ${me.name}',
        );
      }
    });

    test('test_FR_012_AC3_online_minh_thang_phat_win', () {
      for (final me in Mark.values) {
        expect(
          outcomeSound(result: _win(me), mode: GameMode.online, mySide: me),
          SoundEffect.win,
          reason: 'cầm ${me.name}',
        );
      }
    });

    test(
      'test_FR_012_AC3_online_doi_thu_dau_hang_hoac_roi_minh_van_nghe_win',
      () {
        for (final reason in [EndReason.resign, EndReason.leave]) {
          expect(
            outcomeSound(
              result: _win(Mark.o, reason),
              mode: GameMode.online,
              mySide: Mark.o,
            ),
            SoundEffect.win,
            reason: 'đối thủ ${reason.name}',
          );
        }
      },
    );
  });

  group('FR-012 AC4 — tôi thua thì phát lose', () {
    test('test_FR_012_AC4_dau_may_may_thang_phat_lose', () {
      for (final me in Mark.values) {
        expect(
          outcomeSound(result: _win(me.other), mode: GameMode.vsAi, mySide: me),
          SoundEffect.lose,
          reason: 'cầm ${me.name}',
        );
      }
    });

    test('test_FR_012_AC4_online_doi_thu_thang_phat_lose', () {
      expect(
        outcomeSound(
          result: _win(Mark.x),
          mode: GameMode.online,
          mySide: Mark.o,
        ),
        SoundEffect.lose,
      );
    });

    test('test_FR_012_AC4_online_minh_dau_hang_hoac_tu_roi_phat_lose', () {
      for (final reason in [EndReason.resign, EndReason.leave]) {
        expect(
          outcomeSound(
            result: _win(Mark.o, reason),
            mode: GameMode.online,
            mySide: Mark.x,
          ),
          SoundEffect.lose,
          reason: 'mình ${reason.name}',
        );
      }
    });

    test('test_FR_012_AC4_2_nguoi_cung_may_khong_bao_gio_phat_lose', () {
      for (final w in Mark.values) {
        expect(
          outcomeSound(result: _win(w), mode: GameMode.localTwoPlayer),
          isNot(SoundEffect.lose),
        );
      }
    });
  });

  group('FR-012 AC5 — hòa thì cả 2 nghe draw', () {
    test('test_FR_012_AC5_hoa_phat_draw_o_moi_che_do_va_moi_ben', () {
      expect(
        outcomeSound(result: const Draw(), mode: GameMode.localTwoPlayer),
        SoundEffect.draw,
      );
      for (final mode in [GameMode.vsAi, GameMode.online]) {
        for (final me in Mark.values) {
          expect(
            outcomeSound(result: const Draw(), mode: mode, mySide: me),
            SoundEffect.draw,
            reason: '${mode.name}, cầm ${me.name}',
          );
        }
      }
    });

    test('test_FR_012_AC5_am_hoa_khac_am_thang_va_thua', () {
      final draw = outcomeSound(
        result: const Draw(),
        mode: GameMode.online,
        mySide: Mark.x,
      );
      final win = outcomeSound(
        result: _win(Mark.x),
        mode: GameMode.online,
        mySide: Mark.x,
      );
      final lose = outcomeSound(
        result: _win(Mark.o),
        mode: GameMode.online,
        mySide: Mark.x,
      );
      expect({draw, win, lose}, hasLength(3));
      expect(draw, isNot(SoundEffect.place));
    });
  });

  group('outcomeSound — lỗi lập trình', () {
    test('test_FR_012_AC3_outcomeSound_khong_tra_place', () {
      final all = <SoundEffect>[
        outcomeSound(result: _win(Mark.x), mode: GameMode.localTwoPlayer),
        outcomeSound(result: const Draw(), mode: GameMode.localTwoPlayer),
        outcomeSound(result: _win(Mark.x), mode: GameMode.vsAi, mySide: Mark.o),
      ];
      expect(all, isNot(contains(SoundEffect.place)));
    });
  });
}
