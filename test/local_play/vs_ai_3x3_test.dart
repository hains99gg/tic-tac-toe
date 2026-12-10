// Phase 3 — ván đấu với máy trên bàn 3×3 (widget test qua app thật).
// Yêu cầu: FR-006 AC1 (chọn mức, bên đi trước), AC4 (Khó trong app), AC5
// (máy đi sau 0,3–0,8 s, khoá bàn khi chờ), AC6 / NFR-002 (không cần mạng);
// FR-004 AC1 (đấu máy: "Bạn thắng" / "Máy thắng" / "Hòa"), AC2 (Ván mới giữ
// mức và bên đi trước), AC5 (huỷ nước máy đang tính).
// Âm thanh đấu máy: vs_ai_sound_test.dart.
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p3.dart.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p3.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p3.dart';

// Kịch bản ván: nước của người và danh sách ô ưu tiên của AI giả.

/// Người X thắng hàng trên.
const _humanXWins = (
  human: [
    [0, 0],
    [1, 0],
    [2, 0],
  ],
  ai: [
    [0, 1],
    [1, 1],
    [2, 2],
  ],
  line: [
    [0, 0],
    [1, 0],
    [2, 0],
  ],
);

/// Máy O thắng hàng giữa.
const _aiOWins = (
  human: [
    [0, 0],
    [1, 0],
    [2, 2],
  ],
  ai: [
    [0, 1],
    [1, 1],
    [2, 1],
  ],
  line: [
    [0, 1],
    [1, 1],
    [2, 1],
  ],
);

/// Hòa, người X đi nước cuối.
const _drawHumanLast = (
  human: [
    [0, 0],
    [2, 2],
    [2, 0],
    [1, 2],
    [0, 1],
  ],
  ai: [
    [1, 1],
    [0, 2],
    [1, 0],
    [2, 1],
  ],
  line: <List<int>>[],
);

/// Máy X (đi trước) thắng hàng trên; người cầm O.
const _aiXWins = (
  human: [
    [1, 1],
    [2, 2],
  ],
  ai: [
    [0, 0],
    [1, 0],
    [2, 0],
  ],
  line: [
    [0, 0],
    [1, 0],
    [2, 0],
  ],
);

/// Người O (đi sau) thắng chéo phụ.
const _humanOWins = (
  human: [
    [2, 0],
    [1, 1],
    [0, 2],
  ],
  ai: [
    [0, 0],
    [1, 0],
    [2, 1],
  ],
  line: [
    [2, 0],
    [1, 1],
    [0, 2],
  ],
);

/// Hòa, máy X đi nước cuối; người cầm O.
const _drawAiLast = (
  human: [
    [1, 1],
    [0, 2],
    [1, 0],
    [2, 1],
  ],
  ai: [
    [0, 0],
    [2, 2],
    [2, 0],
    [1, 2],
    [0, 1],
  ],
  line: <List<int>>[],
);

RecordingAiFactory _scripted(List<List<int>> script) =>
    RecordingAiFactory(() => ScriptedAi(script));

/// Ghi lại mọi lần app cố mở kết nối HTTP.
class _NoNetworkOverrides extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('Không có mạng (test FR-006 AC6)');
  }
}

bool _resultShown() =>
    [kYouWin, kAiWins, kDraw].any((t) => find.text(t).evaluate().isNotEmpty);

/// Người chơi luôn đi ô trống đầu tiên (theo hàng) cho tới hết ván.
Future<void> _playFirstEmptyUntilEnd(WidgetTester tester) async {
  for (var i = 0; i < 9 && !_resultShown(); i++) {
    final snap = boardSnapshot();
    final idx = snap.indexOf('.');
    expect(idx, isNot(-1), reason: 'bàn đầy mà chưa có kết quả');
    await humanMove(tester, idx % 3, idx ~/ 3);
  }
  expect(_resultShown(), isTrue, reason: 'ván phải kết thúc');
}

/// Kiểm tra chỉ có (3×3, [level]) trong các lần tạo AI, và có ít nhất 1 lần.
void _expectAiCreated(RecordingAiFactory f, Difficulty level) {
  expect(f.created, isNotEmpty, reason: 'app chưa tạo AI');
  expect(
    f.created.every((e) => e == (BoardType.classic3x3, level)),
    isTrue,
    reason: 'AI phải là (classic3x3, ${level.name}), có: ${f.created}',
  );
}

void main() {
  group('FR-006 AC1 — chọn mức và bên đi trước', () {
    testWidgets('test_FR_006_AC1_man_thiet_lap_co_3_muc_va_2_ben', (
      tester,
    ) async {
      await pumpAppP3(tester);
      await openVsAiSetup(tester);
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
      // Chưa bấm Bắt đầu thì chưa có bàn.
      expect(find.byKey(cellKey(0, 0)), findsNothing);
    });

    testWidgets('test_FR_006_AC1_mac_dinh_trung_binh_va_nguoi_di_truoc', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAppP3(tester);
      await openVsAiSetup(tester);
      expect(isOptionSelected(tester, kLevelMedium), isTrue);
      expect(isOptionSelected(tester, kLevelEasy), isFalse);
      expect(isOptionSelected(tester, kLevelHard), isFalse);
      expect(isOptionSelected(tester, kSideFirst), isTrue);
      expect(isOptionSelected(tester, kSideSecond), isFalse);
      handle.dispose();
    });

    testWidgets('test_FR_006_AC1_moi_nhom_chi_1_lua_chon_duoc_chon', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAppP3(tester);
      await openVsAiSetup(tester);
      await tapOption(tester, kLevelHard);
      expect(isOptionSelected(tester, kLevelHard), isTrue);
      expect(isOptionSelected(tester, kLevelMedium), isFalse);
      expect(isOptionSelected(tester, kLevelEasy), isFalse);
      await tapOption(tester, kLevelEasy);
      expect(isOptionSelected(tester, kLevelEasy), isTrue);
      expect(isOptionSelected(tester, kLevelHard), isFalse);
      expect(isOptionSelected(tester, kLevelMedium), isFalse);
      await tapOption(tester, kSideSecond);
      expect(isOptionSelected(tester, kSideSecond), isTrue);
      expect(isOptionSelected(tester, kSideFirst), isFalse);
      // Đổi mức không làm mất lựa chọn bên.
      await tapOption(tester, kLevelMedium);
      expect(isOptionSelected(tester, kSideSecond), isTrue);
      handle.dispose();
    });

    testWidgets(
      'test_FR_006_AC1_bat_dau_mac_dinh_may_muc_trung_binh_nguoi_cam_X',
      (tester) async {
        final factory = RecordingAiFactory();
        await pumpAppP3(tester, aiFactory: factory);
        await openVsAi3x3(tester);
        expect(boardSnapshot(), '.........');
        await humanMove(tester, 1, 1);
        expect(markAt(1, 1), kMarkX);
        expect(countOf(kMarkO), 1, reason: 'máy (O) phải đi 1 nước');
        _expectAiCreated(factory, Difficulty.medium);
      },
    );

    for (final (label, level) in [
      (kLevelEasy, Difficulty.easy),
      (kLevelMedium, Difficulty.medium),
      (kLevelHard, Difficulty.hard),
    ]) {
      testWidgets('test_FR_006_AC1_chon_${level.name}_thi_may_choi_dung_muc', (
        tester,
      ) async {
        final factory = RecordingAiFactory();
        await pumpAppP3(tester, aiFactory: factory);
        await openVsAi3x3(tester, level: label);
        await humanMove(tester, 0, 0);
        expect(countOf(kMarkO), 1);
        _expectAiCreated(factory, level);
      });
    }

    testWidgets('test_FR_006_AC1_nguoi_di_truoc_thi_may_khong_tu_di', (
      tester,
    ) async {
      await pumpAppP3(tester);
      await openVsAi3x3(tester, side: kSideFirst);
      await tester.pump(const Duration(seconds: 3));
      expect(boardSnapshot(), '.........');
      await tapCell(tester, 2, 2);
      expect(markAt(2, 2), kMarkX);
      await waitForAi(tester);
    });

    testWidgets('test_FR_006_AC1_nguoi_di_sau_thi_may_cam_X_di_truoc', (
      tester,
    ) async {
      final factory = RecordingAiFactory();
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAi3x3(tester, side: kSideSecond);
      expect(countOf(kMarkX), 1, reason: 'máy đi nước đầu bằng X');
      expect(countOf(kMarkO), 0);
      final empty = boardSnapshot().indexOf('.');
      await humanMove(tester, empty % 3, empty ~/ 3);
      expect(markAt(empty % 3, empty ~/ 3), kMarkO, reason: 'người cầm O');
      expect(countOf(kMarkX), 2);
      _expectAiCreated(factory, Difficulty.medium);
    });
  });

  group('FR-006 AC4 — Khó trong app thật: người không thắng được', () {
    for (final (side, name) in [
      (kSideFirst, 'di_truoc'),
      (kSideSecond, 'di_sau'),
    ]) {
      testWidgets(
        'test_FR_006_AC4_trong_app_muc_kho_nguoi_${name}_khong_thang',
        (tester) async {
          await pumpAppP3(tester, random: Random(11));
          await openVsAi3x3(tester, level: kLevelHard, side: side);
          await _playFirstEmptyUntilEnd(tester);
          expect(find.text(kYouWin), findsNothing);
        },
      );
    }
  });

  group('FR-006 AC5 — máy đi sau 0,3–0,8 s, khoá bàn khi chờ', () {
    final randoms = <String, Random Function()>{
      'nho_nhat': () => ExtremeRandom(high: false),
      'lon_nhat': () => ExtremeRandom(high: true),
      'seed_1': () => Random(1),
      'seed_2': () => Random(2),
      'seed_3': () => Random(3),
    };

    for (final MapEntry(key: name, value: make) in randoms.entries) {
      testWidgets(
        'test_FR_006_AC5_sau_nuoc_nguoi_may_di_trong_300_800ms_random_$name',
        (tester) async {
          await pumpAppP3(tester, random: make());
          await openVsAi3x3(tester);
          await rawTapCell(tester, 1, 1);
          expect(markCount(), 1);
          await tester.pump(const Duration(milliseconds: 299));
          expect(markCount(), 1, reason: 'máy đi sớm hơn 0,3 s');
          await tester.pump(const Duration(milliseconds: 501));
          await tester.pump();
          expect(markCount(), 2, reason: 'máy chưa đi sau 0,8 s');
          expect(countOf(kMarkO), 1);
          await tester.pumpAndSettle();
        },
      );

      testWidgets(
        'test_FR_006_AC5_may_di_truoc_trong_300_800ms_tu_luc_bat_dau_random_$name',
        (tester) async {
          await pumpAppP3(tester, random: make());
          await openVsAiSetup(tester);
          await tapOption(tester, kSideSecond);
          await pressStart(tester);
          await tester.pump(const Duration(milliseconds: 299));
          expect(markCount(), 0, reason: 'máy đi sớm hơn 0,3 s');
          await tester.pump(const Duration(milliseconds: 501));
          await tester.pump();
          expect(countOf(kMarkX), 1, reason: 'máy chưa đi sau 0,8 s');
          expect(countOf(kMarkO), 0);
          await tester.pumpAndSettle();
        },
      );
    }

    testWidgets('test_FR_006_AC5_dang_cho_may_cham_o_trong_khong_dat_quan', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [2, 2],
        ]),
      );
      await openVsAi3x3(tester);
      await rawTapCell(tester, 1, 1);
      sound.clear();
      await tester.pump(const Duration(milliseconds: 100));
      await rawTapCell(tester, 0, 0);
      await rawTapCell(tester, 2, 0);
      expect(boardSnapshot(), '....X....');
      expect(sound.calls, isEmpty, reason: 'chạm khi bàn khoá không phát âm');
      await waitForAi(tester);
      expect(boardSnapshot(), '....X...O');
      // Máy đi xong thì chạm lại được.
      await tapCell(tester, 0, 0);
      expect(markAt(0, 0), kMarkX);
      await waitForAi(tester);
    });

    testWidgets(
      'test_FR_006_AC5_cham_lien_2_o_truoc_khi_may_di_chi_nhan_o_dau',
      (tester) async {
        await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [1, 1],
          ]),
        );
        await openVsAi3x3(tester);
        // 2 lần chạm trong cùng một khung hình.
        await tester.tap(find.byKey(cellKey(0, 0)));
        await tester.tap(find.byKey(cellKey(2, 2)), warnIfMissed: false);
        await tester.pump();
        expect(boardSnapshot(), 'X........');
        await waitForAi(tester);
        expect(boardSnapshot(), 'X...O....');
      },
    );

    testWidgets('test_FR_006_AC5_may_di_truoc_dang_cho_cham_o_khong_dat_quan', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 0],
        ]),
      );
      await openVsAiSetup(tester);
      await tapOption(tester, kSideSecond);
      await pressStart(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await rawTapCell(tester, 1, 1);
      expect(markCount(), 0);
      expect(sound.calls, isEmpty);
      await waitForAi(tester);
      expect(boardSnapshot(), 'X........');
    });
  });

  group('FR-006 AC6 / NFR-002 — đấu máy không cần mạng', () {
    testWidgets('test_FR_006_AC6_NFR_002_khong_mang_van_dau_may_tron_van', (
      tester,
    ) async {
      final previous = HttpOverrides.current;
      final noNet = _NoNetworkOverrides();
      HttpOverrides.global = noNet;
      addTearDown(() => HttpOverrides.global = previous);

      await pumpAppP3(tester, random: Random(4));
      await openVsAi3x3(tester, level: kLevelEasy);
      await _playFirstEmptyUntilEnd(tester);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(boardSnapshot(), '.........');
      await _playFirstEmptyUntilEnd(tester);
      expect(noNet.attempts, 0, reason: 'đấu máy không được gọi mạng');
      expect(tester.takeException(), isNull);
    });

    test('test_NFR_002_local_play_va_ai_khong_phu_thuoc_online', () {
      final bad = RegExp(
        r'''^\s*(import|export)\s+['"](package:supabase_flutter|package:supabase|package:http/|package:tic_tac_toe/modules/online/)''',
        multiLine: true,
      );
      for (final dir in ['lib/modules/local_play', 'lib/modules/ai']) {
        final files = Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .toList();
        expect(files, isNotEmpty, reason: dir);
        for (final f in files) {
          expect(
            bad.hasMatch(f.readAsStringSync()),
            isFalse,
            reason: '${f.path} phụ thuộc mạng/online',
          );
        }
      }
    });
  });

  group('FR-004 AC1 — kết quả ván đấu máy', () {
    testWidgets('test_FR_004_AC1_dau_may_nguoi_X_thang_hien_Ban_thang', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_humanXWins.ai));
      await openVsAi3x3(tester);
      await humanMoves(tester, _humanXWins.human);
      expectVsAiResult(kYouWin);
      expectWinLine(_humanXWins.line);
    });

    testWidgets('test_FR_004_AC1_dau_may_may_O_thang_hien_May_thang', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_aiOWins.ai));
      await openVsAi3x3(tester);
      await humanMoves(tester, _aiOWins.human);
      expect(boardSnapshot(), 'XX.OOO..X');
      expectVsAiResult(kAiWins);
      expectWinLine(_aiOWins.line);
    });

    testWidgets('test_FR_004_AC1_dau_may_hoa_hien_Hoa_khong_to_o_nao', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_drawHumanLast.ai));
      await openVsAi3x3(tester);
      await humanMoves(tester, _drawHumanLast.human);
      expect(markCount(), 9);
      expectVsAiResult(kDraw);
      expectWinLine(const []);
    });

    testWidgets('test_FR_004_AC1_dau_may_nguoi_cam_O_thang_hien_Ban_thang', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_humanOWins.ai));
      await openVsAi3x3(tester, side: kSideSecond);
      await humanMoves(tester, _humanOWins.human);
      expect(boardSnapshot(), 'XXO.OXO..');
      expectVsAiResult(kYouWin);
      expectWinLine(_humanOWins.line);
    });

    testWidgets('test_FR_004_AC1_dau_may_may_cam_X_thang_hien_May_thang', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_aiXWins.ai));
      await openVsAi3x3(tester, side: kSideSecond);
      await humanMoves(tester, _aiXWins.human);
      expect(boardSnapshot(), 'XXX.O...O');
      expectVsAiResult(kAiWins);
      expectWinLine(_aiXWins.line);
    });

    testWidgets('test_FR_004_AC1_dau_may_hoa_may_di_nuoc_cuoi_hien_Hoa', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_drawAiLast.ai));
      await openVsAi3x3(tester, side: kSideSecond);
      await humanMoves(tester, _drawAiLast.human);
      expect(markCount(), 9);
      expectVsAiResult(kDraw);
      expectWinLine(const []);
    });

    testWidgets('test_FR_004_AC1_dau_may_dang_choi_chua_hien_ket_qua', (
      tester,
    ) async {
      await pumpAppP3(tester, aiFactory: _scripted(_humanXWins.ai));
      await openVsAi3x3(tester);
      await humanMoves(tester, _humanXWins.human.take(2).toList());
      for (final t in [kYouWin, kAiWins, kDraw, kXWins, kOWins]) {
        expect(find.text(t), findsNothing, reason: '"$t" khi ván chưa xong');
      }
    });

    testWidgets('test_FR_004_AC1_dau_may_van_xong_may_khong_di_them', (
      tester,
    ) async {
      final ai = ScriptedAi(_humanXWins.ai);
      await pumpAppP3(tester, aiFactory: RecordingAiFactory(() => ai));
      await openVsAi3x3(tester);
      await humanMoves(tester, _humanXWins.human);
      final board = boardSnapshot();
      final calls = ai.calls;
      await tester.pump(const Duration(seconds: 3));
      await tapCell(tester, 2, 2);
      await waitForAi(tester);
      expect(boardSnapshot(), board);
      expect(ai.calls, calls, reason: 'ván xong không được hỏi AI nữa');
      expectVsAiResult(kYouWin);
    });
  });

  group('FR-004 AC2 — Ván mới giữ chế độ, loại bàn, mức, bên đi trước', () {
    testWidgets('test_FR_004_AC2_dau_may_van_moi_giu_muc_kho_va_nguoi_di_sau', (
      tester,
    ) async {
      final factory = _scripted(_aiXWins.ai);
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAi3x3(tester, level: kLevelHard, side: kSideSecond);
      await humanMoves(tester, _aiXWins.human);
      expectVsAiResult(kAiWins);

      await tester.tap(find.text(kNewGame));
      await tester.pump();
      expect(isConfirmDialogOpen(), isFalse, reason: 'ván đã xong: không hỏi');
      await waitForAi(tester);
      // Máy vẫn đi trước bằng X, bàn 3×3 mới.
      expect(boardSnapshot(), 'X........');
      expectWinLine(const []);
      for (final t in [kYouWin, kAiWins, kDraw]) {
        expect(find.text(t), findsNothing);
      }
      await humanMove(tester, 1, 1);
      expect(markAt(1, 1), kMarkO, reason: 'người vẫn cầm O');
      expect(countOf(kMarkX), 2);
      _expectAiCreated(factory, Difficulty.hard);
    });

    testWidgets(
      'test_FR_004_AC2_dau_may_van_moi_giu_muc_de_va_nguoi_di_truoc',
      (tester) async {
        final factory = _scripted(_humanXWins.ai);
        await pumpAppP3(tester, aiFactory: factory);
        await openVsAi3x3(tester, level: kLevelEasy);
        await humanMoves(tester, _humanXWins.human);
        expectVsAiResult(kYouWin);

        await tester.tap(find.text(kNewGame));
        await tester.pump();
        expect(isConfirmDialogOpen(), isFalse);
        await waitForAi(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(boardSnapshot(), '.........', reason: 'người đi trước: máy chờ');
        await humanMove(tester, 2, 2);
        expect(markAt(2, 2), kMarkX);
        expect(countOf(kMarkO), 1);
        _expectAiCreated(factory, Difficulty.easy);
      },
    );

    testWidgets('test_FR_004_AC2_dau_may_van_moi_choi_lai_den_het_van', (
      tester,
    ) async {
      final factory = _scripted(_aiOWins.ai);
      await pumpAppP3(tester, aiFactory: factory);
      await openVsAi3x3(tester, level: kLevelMedium);
      await humanMoves(tester, _aiOWins.human);
      expectVsAiResult(kAiWins);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await humanMoves(tester, _aiOWins.human);
      expectVsAiResult(kAiWins);
      expectWinLine(_aiOWins.line);
      _expectAiCreated(factory, Difficulty.medium);
    });
  });

  group('FR-004 AC5 — huỷ nước máy đang tính', () {
    testWidgets(
      'test_FR_004_AC5_dong_y_van_moi_luc_dang_cho_may_huy_nuoc_may',
      (tester) async {
        final ai = ScriptedAi([
          [2, 2],
        ]);
        final sound = await pumpAppP3(
          tester,
          aiFactory: RecordingAiFactory(() => ai),
        );
        await openVsAi3x3(tester);
        await rawTapCell(tester, 1, 1);
        await tester.pump(const Duration(milliseconds: 50));
        // Vẫn trong khoảng chờ (< 0,3 s): ván đang dở → hỏi xác nhận.
        await tester.tap(find.text(kNewGame));
        await tester.pump();
        expect(isConfirmDialogOpen(), isTrue);
        await tester.tap(find.text(kConfirm));
        await tester.pump();
        expect(boardSnapshot(), '.........');
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(
          boardSnapshot(),
          '.........',
          reason: 'nước máy cũ không được đặt',
        );
        expect(sound.calls, ['play:place'], reason: 'chỉ có âm quân của người');
        // Ván mới chơi bình thường.
        await humanMove(tester, 0, 0);
        expect(boardSnapshot(), 'X.......O');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'test_FR_004_AC5_dong_y_van_moi_khi_AI_dang_tinh_ket_qua_ve_sau_bi_bo',
      (tester) async {
        final runner = ControlledAiRunner();
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [2, 2],
          ]),
          runner: runner.call,
        );
        await openVsAi3x3(tester);
        await rawTapCell(tester, 1, 1);
        await tester.pump(kAiMaxDelay);
        expect(runner.pending.length, 1, reason: 'AI phải đang tính');
        expect(markCount(), 1);

        await tester.tap(find.text(kNewGame));
        await tester.pumpAndSettle();
        expect(isConfirmDialogOpen(), isTrue);
        await tester.tap(find.text(kConfirm));
        await tester.pumpAndSettle();
        expect(boardSnapshot(), '.........');

        runner.completeAll();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(boardSnapshot(), '.........', reason: 'kết quả AI cũ bị bỏ');
        expect(sound.calls, ['play:place']);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('test_FR_004_AC5_huy_hop_xac_nhan_thi_may_van_di_tiep', (
      tester,
    ) async {
      final runner = ControlledAiRunner();
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [2, 2],
        ]),
        runner: runner.call,
      );
      await openVsAi3x3(tester);
      await rawTapCell(tester, 1, 1);
      await tester.pump(kAiMaxDelay);
      expect(runner.pending.length, 1);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kCancel));
      await tester.pumpAndSettle();
      runner.completeAll();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(boardSnapshot(), '....X...O');
      expect(sound.calls, ['play:place', 'play:place']);
    });

    testWidgets(
      'test_FR_004_AC5_dong_y_roi_van_luc_dang_cho_may_huy_nuoc_may',
      (tester) async {
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [2, 2],
          ]),
        );
        await openVsAi3x3(tester);
        await rawTapCell(tester, 1, 1);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(isConfirmDialogOpen(), isTrue);
        await tester.tap(find.text(kConfirm));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(isOnHomeScreen(), isTrue);
        expect(sound.calls, ['play:place'], reason: 'không có âm của nước máy');
        expect(tester.takeException(), isNull);
        // Vào lại là ván mới trống.
        await openVsAi3x3(tester);
        expect(boardSnapshot(), '.........');
      },
    );

    testWidgets(
      'test_FR_004_AC5_dong_y_roi_van_khi_AI_dang_tinh_ket_qua_ve_sau_bi_bo',
      (tester) async {
        final runner = ControlledAiRunner();
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [2, 2],
          ]),
          runner: runner.call,
        );
        await openVsAi3x3(tester);
        await rawTapCell(tester, 1, 1);
        await tester.pump(kAiMaxDelay);
        expect(runner.pending.length, 1);
        await pressSystemBack(tester);
        expect(isConfirmDialogOpen(), isTrue);
        await tester.tap(find.text(kConfirm));
        await tester.pumpAndSettle();
        expect(isOnHomeScreen(), isTrue);

        runner.completeAll();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(isOnHomeScreen(), isTrue);
        expect(sound.calls, ['play:place']);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'test_FR_004_AC5_may_di_truoc_bam_van_moi_khi_ban_trong_chi_con_1_nuoc_may',
      (tester) async {
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [0, 0],
          ]),
        );
        await openVsAiSetup(tester);
        await tapOption(tester, kSideSecond);
        await pressStart(tester);
        await tester.pump(const Duration(milliseconds: 100));
        expect(markCount(), 0);
        // Bàn còn trống → không hỏi (FR-004 AC3), bắt đầu lại ván.
        await tester.tap(find.text(kNewGame));
        await tester.pump();
        expect(isConfirmDialogOpen(), isFalse);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        // Đúng 1 quân của máy: nước của lần trước bị bỏ.
        expect(boardSnapshot(), 'X........');
        expect(sound.calls, ['play:place']);
      },
    );
  });
}
