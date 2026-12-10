// Hàm dùng chung cho widget test phase 5: dựng app với `OnlineRepository` giả
// và bộ phát âm thanh giả; đi tới sảnh, màn chờ, màn ván online.
// Quy ước cắm vào app: test/helpers/ui_hooks_p5.dart.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tic_tac_toe/app/app.dart';
import 'package:tic_tac_toe/modules/board_ui/board_ui.dart' show InfiniteBoard;
import 'package:tic_tac_toe/modules/online/online.dart'
    show onlineRepositoryProvider;
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'app_harness.dart';
import 'online_fake.dart';
import 'sound_fake.dart';
import 'ui_hooks.dart';
import 'ui_hooks_p2.dart';
import 'ui_hooks_p5.dart';

/// Tên mặc định đã lưu trong Cài đặt cho các test online.
const String kMyName = 'Mon';

/// Dựng app trên màn hình điện thoại dọc. Tên hiển thị đã lưu là [name]
/// (`null` = chưa lưu tên). [prefs] khác `null` thì dùng nguyên [prefs].
Future<RecordingSoundPlayer> pumpAppP5(
  WidgetTester tester,
  FakeOnlineRepository repo, {
  String? name = kMyName,
  Map<String, Object>? prefs,
  RecordingSoundPlayer? sound,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(
    prefs ?? {kPrefDisplayName: ?name},
  );
  final player = sound ?? RecordingSoundPlayer();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        soundOutputProvider.overrideWithValue(player),
        onlineRepositoryProvider.overrideWithValue(repo),
      ],
      child: const TicTacToeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return player;
}

/// Gỡ app khỏi cây widget và chờ thêm vài chu kỳ heartbeat, để mọi hẹn giờ
/// của chế độ online dừng trước khi test kết thúc.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 10));
}

// ---------------------------------------------------------------------------
// Sảnh
// ---------------------------------------------------------------------------

Finder get nameField => find.byKey(kOnlineNameFieldKey);
Finder get codeField => find.byKey(kRoomCodeFieldKey);

/// Màn chính → Chơi online → sảnh.
Future<void> openLobby(WidgetTester tester) async {
  await tester.tap(find.text(kModeOnline));
  await tester.pumpAndSettle();
  expect(nameField, findsOneWidget, reason: 'sảnh phải có ô tên hiển thị');
}

/// Sảnh đang hiện (nhìn thấy cả 2 nút Tạo phòng / Vào phòng).
bool isOnLobby() =>
    find.text(kCreateRoom).hitTestable().evaluate().isNotEmpty &&
    find.text(kJoinRoom).hitTestable().evaluate().isNotEmpty &&
    nameField.evaluate().isNotEmpty;

/// Đang thấy lựa chọn loại bàn.
bool boardChoiceVisible() =>
    find.textContaining(kBoard3x3).hitTestable().evaluate().isNotEmpty &&
    find.textContaining(kBoardInfinite).hitTestable().evaluate().isNotEmpty;

/// Chữ trong ô nhập có key [key].
String fieldText(WidgetTester tester, Finder field) {
  final editable = find.descendant(
    of: field,
    matching: find.byType(EditableText),
  );
  return tester.widget<EditableText>(editable).controller.text;
}

/// Lỗi [text] hiện ngay tại ô [field].
bool errorAtField(Finder field, String text) => find
    .descendant(of: field, matching: find.text(text))
    .evaluate()
    .isNotEmpty;

Future<void> typeName(WidgetTester tester, String name) async {
  await tester.enterText(nameField, name);
  await tester.pump();
}

/// Bấm Tạo phòng; [board] (`kBoard3x3` / `kBoardInfinite`) khác `null` thì
/// chọn luôn loại bàn.
Future<void> tapCreateRoom(WidgetTester tester, {String? board}) async {
  await tester.tap(find.text(kCreateRoom).hitTestable());
  await tester.pumpAndSettle();
  if (board != null) {
    final f = find.textContaining(board).hitTestable();
    expect(f, findsOneWidget, reason: 'lựa chọn bàn "$board"');
    await tester.tap(f);
    await tester.pumpAndSettle();
  }
}

/// Gõ mã rồi bấm Vào phòng.
Future<void> tapJoinRoom(WidgetTester tester, String code) async {
  await tester.enterText(codeField, code);
  await tester.pump();
  await tester.tap(find.text(kJoinRoom).hitTestable());
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Vào phòng
// ---------------------------------------------------------------------------

/// Chủ phòng: màn chính → sảnh → Tạo phòng → [board] → màn chờ.
Future<void> hostWaiting(
  WidgetTester tester, {
  String board = kBoard3x3,
}) async {
  await openLobby(tester);
  await tapCreateRoom(tester, board: board);
  expect(find.text(kWaitingOpponent), findsOneWidget, reason: 'màn chờ');
}

/// Chủ phòng, khách đã vào: đang ở màn ván, mình cầm X, tới lượt mình.
Future<void> hostPlaying(
  WidgetTester tester,
  FakeOnlineRepository repo, {
  String board = kBoard3x3,
}) async {
  await hostWaiting(tester, board: board);
  repo.opponentJoins();
  await tester.pumpAndSettle();
  expectOnlineGameScreen();
}

/// Khách: màn chính → sảnh → gõ mã → Vào phòng → màn ván (đối thủ cầm X).
Future<void> guestPlaying(
  WidgetTester tester,
  FakeOnlineRepository repo, {
  String code = 'K7M2QX',
}) async {
  await openLobby(tester);
  await tapJoinRoom(tester, code);
  expectOnlineGameScreen();
}

bool isOnlineBoardShown() =>
    find.byKey(cellKey(0, 0)).evaluate().isNotEmpty ||
    find.byType(InfiniteBoard).evaluate().isNotEmpty;

void expectOnlineGameScreen() {
  expect(isOnlineBoardShown(), isTrue, reason: 'phải ở màn ván online');
  expect(
    find.text(kWaitingOpponent),
    findsNothing,
    reason: 'không còn màn chờ',
  );
}

// ---------------------------------------------------------------------------
// Thao tác trong ván
// ---------------------------------------------------------------------------

/// Chạm ô 3×3 và chờ máy chủ (giả) trả lời.
Future<void> onlineTap(WidgetTester tester, int x, int y) async {
  await tester.tap(find.byKey(cellKey(x, y)), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Nhiều nước: mình [mine] xen kẽ đối thủ [theirs] (mình đi trước).
Future<void> playAlternating(
  WidgetTester tester,
  FakeOnlineRepository repo, {
  required List<List<int>> mine,
  required List<List<int>> theirs,
}) async {
  for (var i = 0; i < mine.length; i++) {
    await onlineTap(tester, mine[i][0], mine[i][1]);
    if (i < theirs.length) {
      repo.opponentMoves(theirs[i][0], theirs[i][1]);
      await tester.pumpAndSettle();
    }
  }
}

Future<void> tapButton(WidgetTester tester, String text) async {
  final f = find.text(text).hitTestable();
  expect(f, findsOneWidget, reason: 'nút "$text"');
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> confirmDialog(WidgetTester tester) => tapButton(tester, kConfirm);
Future<void> cancelDialog(WidgetTester tester) => tapButton(tester, kCancel);

/// Bấm Rời phòng; nếu có hộp xác nhận thì đồng ý.
Future<void> leaveAndConfirmIfAsked(WidgetTester tester) async {
  await tapButton(tester, kLeaveRoom);
  if (isConfirmDialogOpen()) await confirmDialog(tester);
}

/// Chỉ có đúng một kết quả online [text] (`kYouWin`/`kYouLose`/`kDraw`).
void expectOnlineResult(String? text) {
  for (final t in [kYouWin, kYouLose, kDraw]) {
    expect(
      find.text(t),
      t == text ? findsOneWidget : findsNothing,
      reason: t == text ? 'phải hiện "$t"' : 'không được hiện "$t"',
    );
  }
  for (final t in [kXWins, kOWins, kAiWins]) {
    expect(find.text(t), findsNothing, reason: 'online không hiện "$t"');
  }
}

/// Đi tới khi heartbeat kế tiếp đã chạy (tối đa 4 s) và giao diện cập nhật.
Future<void> pumpHeartbeat(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

/// Đưa app xuống nền (`inactive` → `hidden` → `paused`).
Future<void> goBackground(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pump();
}

/// Đưa app lại foreground (`hidden` → `inactive` → `resumed`).
Future<void> goForeground(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
}

// ---------------------------------------------------------------------------
// Clipboard
// ---------------------------------------------------------------------------

/// Bắt các lần app chép vào clipboard. Trả về danh sách chữ đã chép.
List<String> captureClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}
