// Phase 4 — đấu với máy trên bàn vô hạn (widget test qua app thật), và hai
// việc chuyển tiếp từ converge phase 3 cho bàn 3×3.
// Yêu cầu: FR-007 AC1 (chọn mức, bên đi trước trên bàn vô hạn), AC6 (máy đặt
// quân ≤ 1,5 s tính từ lúc tới lượt máy; giao diện vẫn cuộn/chạm được khi máy
// nghĩ), AC7 (không cần mạng), AC8 (máy đi trước → (0,0)); FR-001 AC2 (đấu máy
// chọn Vô hạn → vào ván vô hạn); FR-004 AC1 ("Bạn thắng" / "Máy thắng", tô
// đường thắng trên bàn vô hạn), AC2 (Ván mới giữ bàn vô hạn, mức, bên đi
// trước), AC5 (huỷ nước máy trên bàn vô hạn, kể cả nước dự phòng).
// 3×3 (Mon chốt 2026-12-10, xem ui_hooks_p4.dart): AI được gọi ngay khi tới
// lượt máy, máy đặt quân lúc max(độ trễ, tính xong) — FR-006 AC5 không còn
// vượt 800 ms; Isolate lỗi/quá giờ thì tính lại đúng mức đã chọn — FR-006 AC4.
// Điểm bám: test/helpers/ui_hooks_p3.dart, ui_hooks_p4.dart.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p3.dart';
import '../helpers/app_harness_p4.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p3.dart';

Cell c(int x, int y) => (x: x, y: y);

const Duration ms1 = Duration(milliseconds: 1);
Duration ms(int n) => Duration(milliseconds: n);

/// Bộ chạy AI luôn báo lỗi (như Isolate hỏng).
Future<Cell> failingRunner(AiPlayer ai, GameState state) async =>
    throw StateError('Isolate lỗi (test)');

void expectVsAiResultOnly(String text) {
  for (final t in [kYouWin, kAiWins]) {
    expect(find.text(t), t == text ? findsOneWidget : findsNothing);
  }
  expect(find.text(kXWins), findsNothing);
  expect(find.text(kOWins), findsNothing);
  expect(find.text(kDraw), findsNothing);
}

class _NoNetworkOverrides extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('Không có mạng (test FR-007 AC7)');
  }
}

void main() {
  group('FR-007 AC1, FR-001 AC2 — thiết lập đấu máy bàn vô hạn', () {
    testWidgets('test_FR_007_AC1_vo_han_co_3_muc_2_ben_mac_dinh_TB_di_truoc', (
      tester,
    ) async {
      await pumpAppP3(tester);
      await openVsAiInfiniteSetup(tester);
      for (final t in [
        kLevelEasy,
        kLevelMedium,
        kLevelHard,
        kSideFirst,
        kSideSecond,
        kStart,
      ]) {
        expect(find.text(t), findsOneWidget, reason: '"$t"');
      }
      expect(isOptionSelected(tester, kLevelMedium), isTrue);
      expect(isOptionSelected(tester, kLevelEasy), isFalse);
      expect(isOptionSelected(tester, kLevelHard), isFalse);
      expect(isOptionSelected(tester, kSideFirst), isTrue);
      expect(isOptionSelected(tester, kSideSecond), isFalse);
      expect(infiniteBoardFinder, findsNothing, reason: 'chưa vào ván');
    });

    for (final (label, level) in [
      (kLevelEasy, Difficulty.easy),
      (kLevelMedium, Difficulty.medium),
      (kLevelHard, Difficulty.hard),
    ]) {
      testWidgets(
        'test_FR_007_AC1_FR_001_AC2_chon_${level.name}_vao_ban_vo_han',
        (tester) async {
          final factory = infScripted(const []);
          await pumpAppP3(tester, aiFactory: factory);
          await openVsAiInfinite(tester, level: label);
          expectInfiniteBoardShown();
          expect(
            infCells(tester),
            isEmpty,
            reason: 'người đi trước, bàn trống',
          );
          await humanInfMove(tester, 1, 1);
          expect(infCells(tester).length, 2, reason: 'máy đã đáp');
          expect(factory.created, isNotEmpty);
          expect(
            factory.created.every((e) => e == (BoardType.infinite, level)),
            isTrue,
            reason: 'AI phải là (infinite, ${level.name}): ${factory.created}',
          );
        },
      );
    }

    testWidgets('test_FR_007_AC1_nguoi_di_sau_may_cam_X_di_nuoc_dau', (
      tester,
    ) async {
      final factory = infScripted(const [
        [2, -1],
      ]);
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAiInfinite(tester, side: kSideSecond);
      expect(infCells(tester), {c(2, -1): Mark.x});
      // Người cầm O.
      await humanInfMove(tester, 0, 0);
      expect(infCells(tester)[c(0, 0)], Mark.o);
    });
  });

  group('FR-007 AC8 — máy đi trước trên bàn trống đặt (0,0) (AI thật)', () {
    for (final label in [kLevelEasy, kLevelMedium, kLevelHard]) {
      testWidgets('test_FR_007_AC8_trong_app_muc_${_slug(label)}_may_di_0_0', (
        tester,
      ) async {
        await pumpAppP3(tester);
        await openVsAiInfinite(tester, level: label, side: kSideSecond);
        expect(infCells(tester), {c(0, 0): Mark.x});
        expect(find.text(kTurnO), findsOneWidget);
      });
    }
  });

  group('FR-007 AC6 — ≤ 1,5 s tính từ lúc tới lượt máy (song song)', () {
    testWidgets('test_FR_007_AC6_AI_duoc_goi_ngay_khi_toi_luot_may', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const []),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      expect(
        runner.pending.length,
        1,
        reason: 'phải gọi AI ngay ở khung hình đầu, trước độ trễ',
      );
      expect(runner.pending.single.state.cells, {c(0, 0): Mark.x});
    });

    testWidgets('test_FR_007_AC6_tinh_xong_som_dat_quan_dung_luc_het_tre_800', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [1, 1],
        ]),
        runner: runner.call,
        random: ExtremeRandom(high: true), // trễ 800 ms
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(100));
      runner.completeAll();
      await tester.pump(ms(698)); // tới T0 + 798
      expect(infCells(tester).length, 1, reason: 'chưa hết độ trễ');
      await tester.pump(ms(3)); // T0 + 801
      expect(infCells(tester), {c(0, 0): Mark.x, c(1, 1): Mark.o});
    });

    testWidgets('test_FR_007_AC6_tinh_lau_1000ms_dat_quan_ngay_khi_xong', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [1, 1],
        ]),
        runner: runner.call,
        random: ExtremeRandom(high: false), // trễ 300 ms
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(999));
      expect(infCells(tester).length, 1, reason: 'AI chưa tính xong');
      runner.completeAll();
      await tester.pump();
      await tester.pump(ms(16));
      expect(
        infCells(tester)[c(1, 1)],
        Mark.o,
        reason: 'đặt ngay khi tính xong, không cộng thêm độ trễ',
      );
    });

    for (final high in [false, true]) {
      testWidgets(
        'test_FR_007_AC6_AI_treo_dat_nuoc_du_phong_trong_1_5s_tre_${high ? 800 : 300}',
        (tester) async {
          final runner = ControlledAiRunner();
          final factory = infScripted(const [
            [1, 1],
          ]);
          final sound = await pumpAppP3(
            tester,
            aiFactory: factory,
            runner: runner.call,
            random: ExtremeRandom(high: high),
          );
          await openVsAiInfinite(tester, level: kLevelHard);
          await rawTapInfCell(tester, 0, 0);
          await tester.pump(ms(1500));
          await tester.pump();
          expect(
            infCells(tester).length,
            2,
            reason: 'máy phải có quân trong 1,5 s kể từ lúc tới lượt',
          );
          expect(
            factory.created,
            contains((BoardType.infinite, Difficulty.medium)),
            reason: 'nước dự phòng là của mức Trung bình (plan §8.2)',
          );
          // Kết quả về muộn của AI Khó bị bỏ.
          runner.completeAll();
          await tester.pump();
          await tester.pumpAndSettle();
          expect(infCells(tester).length, 2);
          expect(sound.calls.where((s) => s == 'play:place').length, 2);
          expect(find.text(kTurnX), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('test_FR_007_AC6_AI_loi_dung_nuoc_du_phong_sau_do_tre', (
      tester,
    ) async {
      final factory = infScripted(const [
        [1, 1],
      ]);
      await pumpAppP3(
        tester,
        aiFactory: factory,
        runner: failingRunner,
        random: ExtremeRandom(high: false), // trễ 300 ms
      );
      await openVsAiInfinite(tester, level: kLevelHard);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(298));
      expect(infCells(tester).length, 1, reason: 'không sớm hơn 300 ms');
      await tester.pump(ms(4));
      expect(infCells(tester)[c(1, 1)], Mark.o);
      expect(
        factory.created,
        contains((BoardType.infinite, Difficulty.medium)),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('test_FR_007_AC6_may_nghi_van_vuot_cuon_duoc', (tester) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const []),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      final before = cellRectOnScreen(tester, 0, 0).center;
      await tester.dragFrom(
        viewportRect(tester).center,
        const Offset(-120, 80),
      );
      await tester.pump(ms(50));
      await tester.pump(ms(50));
      final after = cellRectOnScreen(tester, 0, 0).center;
      expect(runner.pending.length, 1, reason: 'máy vẫn đang nghĩ');
      expect((after - before).distance, greaterThan(60), reason: 'phải cuộn');
      await pinchBoard(tester, 120);
      expect(runner.pending.single.done.isCompleted, isFalse);
      expect(infCells(tester).length, 1);
    });

    testWidgets('test_FR_007_AC6_may_nghi_cham_o_trong_khong_dat_quan', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      final sound = await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [1, 1],
        ]),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(50));
      await rawTapInfCell(tester, -1, -1);
      await tester.pump(ms(50));
      expect(infCells(tester), {c(0, 0): Mark.x});
      expect(sound.calls, ['play:place']);
      runner.completeAll();
      await tester.pump();
      await waitForAi(tester);
      expect(infCells(tester), {c(0, 0): Mark.x, c(1, 1): Mark.o});
    });

    testWidgets('test_FR_007_AC6_may_nghi_nut_ve_nuoc_cuoi_van_dung_duoc', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const []),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.dragFrom(
        viewportRect(tester).center,
        const Offset(-300, -300),
      );
      await tester.pump(ms(100));
      await tester.pump(ms(100));
      expect(isCellFullyVisible(tester, 0, 0), isFalse);
      await tester.tap(lastMoveButton);
      await tester.pump(ms(100));
      await tester.pump(ms(400));
      expect(runner.pending.length, 1);
      expect(isCellFullyVisible(tester, 0, 0), isTrue);
    });
  });

  group('FR-007 AC7 — không cần mạng', () {
    testWidgets('test_FR_007_AC7_vo_han_dau_may_khong_mang_tron_van', (
      tester,
    ) async {
      final net = _NoNetworkOverrides();
      await HttpOverrides.runZoned(() async {
        await pumpAppP3(
          tester,
          aiFactory: infScripted(const [
            [-2, 2],
            [-1, 2],
            [0, 2],
            [1, 2],
          ]),
        );
        await openVsAiInfinite(tester);
        for (var x = -2; x <= 2; x++) {
          await humanInfMove(tester, x, 0);
        }
      }, createHttpClient: net.createHttpClient);
      expectVsAiResultOnly(kYouWin);
      expect(net.attempts, 0);
    });
  });

  group('FR-004 AC1 — kết quả đấu máy trên bàn vô hạn', () {
    testWidgets('test_FR_004_AC1_vo_han_nguoi_thang_hien_Ban_thang_to_duong', (
      tester,
    ) async {
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [-2, 2],
          [-1, 2],
          [0, 2],
          [1, 2],
        ]),
      );
      await openVsAiInfinite(tester);
      for (var x = -2; x <= 2; x++) {
        await humanInfMove(tester, x, 0);
      }
      expectVsAiResultOnly(kYouWin);
      expect(infCells(tester).length, 9, reason: 'máy không đi thêm');
      final board = infiniteBoard(tester);
      expect(board.winLine.toSet(), {for (var x = -2; x <= 2; x++) c(x, 0)});
      final shot = await captureBoard(tester);
      final normal = shot.background(cellRectOnScreen(tester, 3, -3));
      for (var x = -2; x <= 2; x++) {
        expect(
          clearlyDifferent(
            shot.background(cellRectOnScreen(tester, x, 0)),
            normal,
          ),
          isTrue,
          reason: 'ô ($x,0) phải tô nổi bật',
        );
      }
      expect(
        clearlyDifferent(
          shot.background(cellRectOnScreen(tester, 0, 2)),
          normal,
        ),
        isFalse,
        reason: 'quân của máy không thuộc đường thắng',
      );
    });

    testWidgets('test_FR_004_AC1_vo_han_may_thang_hien_May_thang', (
      tester,
    ) async {
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [-2, -2],
          [-1, -2],
          [0, -2],
          [1, -2],
          [2, -2],
        ]),
      );
      await openVsAiInfinite(tester);
      for (final m in const [
        [-3, 2],
        [-1, 2],
        [1, 2],
        [3, 2],
        [-3, 3],
      ]) {
        await humanInfMove(tester, m[0], m[1]);
      }
      expectVsAiResultOnly(kAiWins);
      expect(infiniteBoard(tester).winLine.toSet(), {
        for (var x = -2; x <= 2; x++) c(x, -2),
      });
      // Ván xong: chạm ô trống không đặt quân.
      await tapInfCell(tester, 0, 0);
      expect(infCells(tester).length, 10);
    });

    testWidgets('test_FR_004_AC1_vo_han_nguoi_cam_O_thang_hien_Ban_thang', (
      tester,
    ) async {
      await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [0, 0],
          [3, 3],
          [-3, 3],
          [3, -3],
          [-3, -3],
        ]),
      );
      await openVsAiInfinite(tester, side: kSideSecond);
      for (var x = -2; x <= 2; x++) {
        await humanInfMove(tester, x, 1);
      }
      expectVsAiResultOnly(kYouWin);
    });
  });

  group('FR-004 AC2 — Ván mới giữ bàn vô hạn, mức, bên đi trước', () {
    testWidgets('test_FR_004_AC2_vo_han_van_moi_giu_muc_kho_va_nguoi_di_sau', (
      tester,
    ) async {
      final factory = infScripted(const [
        [0, 0],
        [-2, 2],
        [-1, 2],
        [0, 2],
        [1, 2],
      ]);
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAiInfinite(tester, level: kLevelHard, side: kSideSecond);
      for (var x = -2; x <= 2; x++) {
        await humanInfMove(tester, x, -1);
      }
      expectVsAiResultOnly(kYouWin);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(
        isConfirmDialogOpen(),
        isFalse,
        reason: 'ván đã xong thì không hỏi',
      );
      await waitForAi(tester);
      expectInfiniteBoardShown();
      expect(infCells(tester), {
        c(0, 0): Mark.x,
      }, reason: 'ván mới: máy vẫn cầm X và đi trước');
      expect(find.text(kYouWin), findsNothing);
      expect(
        factory.created.every(
          (e) => e == (BoardType.infinite, Difficulty.hard),
        ),
        isTrue,
        reason: 'vẫn mức Khó: ${factory.created}',
      );
      expect(originOffsetFromCenter(tester), lessThanOrEqualTo(1.0));
    });

    testWidgets('test_FR_004_AC2_vo_han_van_moi_giu_muc_de_va_nguoi_di_truoc', (
      tester,
    ) async {
      final factory = infScripted(const [
        [3, 3],
      ]);
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAiInfinite(tester, level: kLevelEasy);
      await humanInfMove(tester, 0, 0);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      await waitForAi(tester);
      expect(infCells(tester), isEmpty, reason: 'người đi trước, bàn trống');
      await humanInfMove(tester, 1, 0);
      expect(infCells(tester), {c(1, 0): Mark.x, c(3, 3): Mark.o});
      expect(
        factory.created.every(
          (e) => e == (BoardType.infinite, Difficulty.easy),
        ),
        isTrue,
      );
    });
  });

  group('FR-004 AC5 — huỷ nước máy trên bàn vô hạn', () {
    testWidgets('test_FR_004_AC5_vo_han_van_moi_luc_may_nghi_bo_ket_qua_muon', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      final sound = await pumpAppP3(
        tester,
        aiFactory: infScripted(const [
          [1, 1],
        ]),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(200));
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kConfirm));
      await tester.pump();
      // Quá mốc 1,5 s: nước dự phòng của ván cũ cũng không được đặt.
      await tester.pump(ms(2000));
      runner.completeAll();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(infCells(tester), isEmpty);
      expect(sound.calls, ['play:place']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('test_FR_004_AC5_vo_han_roi_van_luc_may_nghi_khong_dat_quan', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      final sound = await pumpAppP3(
        tester,
        aiFactory: infScripted(const []),
        runner: runner.call,
      );
      await openVsAiInfinite(tester);
      await rawTapInfCell(tester, 0, 0);
      await tester.pump(ms(100));
      await pressSystemBack(tester);
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      expect(isOnHomeScreen(), isTrue);
      await tester.pump(ms(2000));
      runner.completeAll();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:place']);
      expect(tester.takeException(), isNull);
    });
  });

  group('FR-007 AC6, FR-004 AC3 — hộp xác nhận mở thì máy chờ', () {
    testWidgets(
      'test_FR_007_AC6_hop_van_moi_mo_qua_1_5s_may_chua_dat_huy_thi_dat',
      (tester) async {
        final runner = ControlledAiRunner();
        final sound = await pumpAppP3(
          tester,
          aiFactory: infScripted(const [
            [1, 1],
          ]),
          runner: runner.call,
        );
        await openVsAiInfinite(tester);
        await rawTapInfCell(tester, 0, 0);
        await tester.pump(ms(100));
        await tester.tap(find.text(kNewGame));
        await tester.pump();
        expect(isConfirmDialogOpen(), isTrue);
        runner.completeAll();
        await tester.pump(ms(2000));
        expect(infCells(tester).length, 1, reason: 'hộp đang mở: máy chờ');
        expect(sound.calls, ['play:place']);
        await tester.tap(find.text(kCancel));
        await tester.pumpAndSettle();
        expect(infCells(tester), {c(0, 0): Mark.x, c(1, 1): Mark.o});
        expect(sound.calls, ['play:place', 'play:place']);
      },
    );

    testWidgets(
      'test_FR_006_AC5_3x3_hop_van_moi_mo_qua_1_5s_dong_y_khong_co_nuoc_may',
      (tester) async {
        final runner = ControlledAiRunner();
        final sound = await pumpAppP3(
          tester,
          aiFactory: RecordingAiFactory(
            () => ScriptedAi(const [
              [2, 2],
            ]),
          ),
          runner: runner.call,
        );
        await openVsAi3x3(tester);
        await rawTapCell(tester, 1, 1);
        await tester.pump(ms(100));
        await tester.tap(find.text(kNewGame));
        await tester.pump();
        await tester.pump(ms(2000));
        expect(markCount(), 1, reason: 'hộp đang mở: máy chờ');
        await tester.tap(find.text(kConfirm));
        await tester.pumpAndSettle();
        runner.completeAll();
        await tester.pump();
        await tester.pumpAndSettle();
        expect(boardSnapshot(), '.........');
        expect(sound.calls, ['play:place']);
      },
    );

    testWidgets(
      'test_FR_001_AC3_vo_han_hop_roi_van_mo_may_chua_dat_huy_thi_dat',
      (tester) async {
        final runner = ControlledAiRunner();
        await pumpAppP3(
          tester,
          aiFactory: infScripted(const [
            [1, 1],
          ]),
          runner: runner.call,
        );
        await openVsAiInfinite(tester);
        await rawTapInfCell(tester, 0, 0);
        await tester.pump(ms(100));
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(isConfirmDialogOpen(), isTrue);
        await tester.pump(ms(2000));
        expect(infCells(tester).length, 1);
        await tester.tap(find.text(kCancel));
        await tester.pumpAndSettle();
        expect(
          infCells(tester).length,
          2,
          reason: 'nước dự phòng đặt khi hộp đóng',
        );
      },
    );
  });

  group('3×3 — chuyển tiếp từ converge phase 3 (FR-006 AC4, AC5)', () {
    testWidgets('test_FR_006_AC5_3x3_AI_goi_ngay_dat_quan_luc_het_tre', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      await pumpAppP3(
        tester,
        aiFactory: RecordingAiFactory(
          () => ScriptedAi(const [
            [2, 2],
          ]),
        ),
        runner: runner.call,
        random: ExtremeRandom(high: true), // trễ 800 ms
      );
      await openVsAi3x3(tester);
      await rawTapCell(tester, 1, 1);
      expect(runner.pending.length, 1, reason: 'gọi AI ngay khi tới lượt máy');
      await tester.pump(ms(50));
      runner.completeAll();
      await tester.pump(ms(747)); // T0 + 797
      expect(markCount(), 1);
      await tester.pump(ms(5)); // T0 + 802: không cộng thêm thời gian tính
      expect(boardSnapshot(), '....X...O');
    });

    testWidgets('test_FR_006_AC4_3x3_isolate_loi_kho_tinh_lai_dung_muc_kho', (
      tester,
    ) async {
      final factory = RecordingAiFactory(
        () => ScriptedAi(const [
          [2, 2],
        ]),
      );
      await pumpAppP3(tester, aiFactory: factory, runner: failingRunner);
      await openVsAi3x3(tester, level: kLevelHard);
      await humanMove(tester, 1, 1);
      expect(boardSnapshot(), '....X...O', reason: 'nước của AI mức đã chọn');
      expect(factory.created, isNotEmpty);
      expect(
        factory.created.every(
          (e) => e == (BoardType.classic3x3, Difficulty.hard),
        ),
        isTrue,
        reason: 'không được tạo AI mức khác: ${factory.created}',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('test_FR_006_AC4_3x3_isolate_loi_kho_that_van_khong_thua', (
      tester,
    ) async {
      // AI Khó thật, Isolate luôn lỗi: máy vẫn chặn được (Trung bình ngẫu
      // nhiên có thể đi sai ở nước đầu, Khó thì không).
      await pumpAppP3(tester, runner: failingRunner, random: Random(3));
      await openVsAi3x3(tester, level: kLevelHard);
      await humanMove(tester, 0, 0);
      // Nước đúng duy nhất của Khó khi X ở góc: ô giữa.
      expect(markAt(1, 1), kMarkO);
    });

    testWidgets('test_FR_006_AC5_3x3_AI_treo_dat_quan_trong_1_5s_dung_muc', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      final factory = RecordingAiFactory(
        () => ScriptedAi(const [
          [2, 2],
        ]),
      );
      await pumpAppP3(tester, aiFactory: factory, runner: runner.call);
      await openVsAi3x3(tester, level: kLevelEasy);
      await rawTapCell(tester, 1, 1);
      await tester.pump(ms(1500));
      await tester.pump();
      expect(boardSnapshot(), '....X...O');
      expect(
        factory.created.every(
          (e) => e == (BoardType.classic3x3, Difficulty.easy),
        ),
        isTrue,
        reason: '3×3 không dùng dự phòng Trung bình: ${factory.created}',
      );
      runner.completeAll();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(markCount(), 2);
    });
  });
}

String _slug(String label) => switch (label) {
  kLevelEasy => 'de',
  kLevelMedium => 'trung_binh',
  _ => 'kho',
};
