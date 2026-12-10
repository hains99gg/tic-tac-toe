// Màn Chơi online: sảnh (tạo/vào phòng), màn chờ, màn ván (T-518, T-519).

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/board_ui/board_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/settings/settings.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'errors.dart';
import 'models.dart';
import 'online_game_controller.dart';
import 'online_repository.dart';
import 'room_code.dart';

typedef OpenSettings = void Function(BuildContext context);

/// Mở sảnh Chơi online từ màn chính.
Future<void> openOnlineLobby(BuildContext context, OpenSettings onOpenSettings) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OnlineLobbyScreen(onOpenSettings: onOpenSettings),
      ),
    );

Future<bool> _confirm(BuildContext context, String title, String message) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(c).pop(false),
          child: const Text('Huỷ'),
        ),
        TextButton(
          onPressed: () => Navigator.of(c).pop(true),
          child: const Text('Đồng ý'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

// ===========================================================================
// Sảnh
// ===========================================================================

class OnlineLobbyScreen extends ConsumerStatefulWidget {
  const OnlineLobbyScreen({super.key, required this.onOpenSettings});

  final OpenSettings onOpenSettings;

  @override
  ConsumerState<OnlineLobbyScreen> createState() => _LobbyState();
}

class _LobbyState extends ConsumerState<OnlineLobbyScreen> {
  late final TextEditingController _name;
  final _code = TextEditingController();
  String? _nameError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: ref.read(settingsProvider).displayName);
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _validName() {
    final err = validateDisplayName(_name.text);
    setState(
      () => _nameError = err == null
          ? null
          : const AppError(AppErrorCode.invalidName).message,
    );
    return err == null ? _name.text.trim() : null;
  }

  Future<void> _create() async {
    if (_busy) return;
    final name = _validName();
    if (name == null) return;
    final type = await showDialog<BoardType>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Chọn loại bàn'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(c).pop(BoardType.classic3x3),
            child: const Text('3×3'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(c).pop(BoardType.infinite),
            child: const Text('Vô hạn'),
          ),
        ],
      ),
    );
    if (type == null || !mounted) return;
    await _enter(name, (repo) => repo.createRoom(type, name));
  }

  Future<void> _join() async {
    if (_busy) return;
    final name = _validName();
    if (name == null) return;
    final code = normalizeRoomCode(_code.text);
    if (!isValidRoomCode(code)) {
      _snack(context, const AppError(AppErrorCode.invalidCode).message);
      return;
    }
    await _enter(name, (repo) => repo.joinRoom(code, name));
  }

  Future<void> _enter(
    String name,
    Future<RoomSnapshot> Function(OnlineRepository repo) call,
  ) async {
    final repo = ref.read(onlineRepositoryProvider);
    setState(() => _busy = true);
    try {
      if (!await repo.hasNetwork()) {
        throw const AppError(AppErrorCode.network);
      }
      await repo.ensureSignedIn();
      final snap = await call(repo);
      ref.read(settingsProvider.notifier).setDisplayName(name);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              RoomScreen(initial: snap, onOpenSettings: widget.onOpenSettings),
        ),
      );
    } on AppError catch (e) {
      if (mounted) _snack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chơi online'),
        actions: [
          IconButton(
            tooltip: 'Cài đặt',
            icon: const Icon(Icons.settings),
            onPressed: () => widget.onOpenSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              key: const ValueKey<String>('online-name'),
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Tên hiển thị',
                border: const OutlineInputBorder(),
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _create, child: const Text('Tạo phòng')),
            const SizedBox(height: 32),
            TextField(
              key: const ValueKey<String>('room-code'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Mã phòng',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: _join, child: const Text('Vào phòng')),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Màn phòng (chờ + ván)
// ===========================================================================

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({
    super.key,
    required this.initial,
    required this.onOpenSettings,
  });

  final RoomSnapshot initial;
  final OpenSettings onOpenSettings;

  @override
  ConsumerState<RoomScreen> createState() => _RoomState();
}

class _RoomState extends ConsumerState<RoomScreen> {
  late final OnlineGameController _c;
  late final AppLifecycleListener _life;
  final _boardKey = GlobalKey<InfiniteBoardState>();
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _c = OnlineGameController(
      repo: ref.read(onlineRepositoryProvider),
      sound: ref.read(soundPlayerProvider),
      initial: widget.initial,
    );
    _c.message.addListener(_onMessage);
    _life = AppLifecycleListener(onStateChange: _c.onAppLifecycle);
    _c.start();
  }

  @override
  void dispose() {
    _life.dispose();
    _c.message.removeListener(_onMessage);
    _c.dispose();
    super.dispose();
  }

  void _onMessage() {
    final e = _c.message.value;
    if (e == null || !mounted) return;
    _c.message.value = null;
    if (e.code == AppErrorCode.leftByTimeout) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).popUntil((r) => r.isFirst);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    _snack(context, e.message);
  }

  Future<void> _leave({required bool ask}) async {
    if (_leaving) return;
    final status = _c.room.status;
    if (ask && status != RoomStatus.finished) {
      final ok = await _confirm(
        context,
        'Rời phòng?',
        status == RoomStatus.playing
            ? 'Rời ván đang chơi là thua.'
            : 'Phòng sẽ bị xoá.',
      );
      if (!ok || !mounted) return;
    }
    _leaving = true;
    final nav = Navigator.of(context);
    final f = _c.leave();
    nav.popUntil((r) => r.isFirst);
    await f;
  }

  Future<void> _resign() async {
    final ok = await _confirm(
      context,
      'Đầu hàng?',
      'Đối thủ sẽ thắng ván này.',
    );
    if (ok) await _c.resign();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(ask: true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chơi online'),
          actions: [
            IconButton(
              tooltip: 'Cài đặt',
              icon: const Icon(Icons.settings),
              onPressed: () => widget.onOpenSettings(context),
            ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _c,
            builder: (context, _) => _c.room.status == RoomStatus.waiting
                ? _waiting(context)
                : _game(context),
          ),
        ),
      ),
    );
  }

  Widget _waiting(BuildContext context) {
    final code = _c.room.code;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Mã phòng'),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(code, style: Theme.of(context).textTheme.headlineMedium),
              IconButton(
                tooltip: 'Sao chép',
                icon: const Icon(Icons.copy),
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Đang chờ đối thủ'),
        ],
      ),
    );
  }

  Widget _game(BuildContext context) {
    final r = _c.room;
    final finished = r.result != null;
    final infinite = r.boardType == BoardType.infinite;
    final myMark = r.myMark == Mark.x ? 'X' : 'O';
    final oppMark = r.myMark == Mark.x ? 'O' : 'X';
    String? resultText;
    if (finished) {
      resultText = r.result == 'draw'
          ? 'Hòa'
          : (r.result == myMark ? 'Bạn thắng' : 'Bạn thua');
    }
    final winLine = finished ? r.winLine : const <Cell>[];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(infinite ? 'Bàn vô hạn' : 'Bàn 3×3'),
          Text('${r.myName} ($myMark) · ${r.opponentName ?? ''} ($oppMark)'),
          const SizedBox(height: 8),
          Text(
            resultText ?? (_c.myTurn ? 'Lượt của bạn' : 'Lượt đối thủ'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (!r.opponentInRoom)
            const Text('Đối thủ đã rời phòng')
          else if (!_c.opponentOnline)
            const Text('Đối thủ đang offline'),
          if (finished && r.opponentInRoom && r.rematchByMe)
            const Text('Đang chờ đối thủ đồng ý'),
          const SizedBox(height: 8),
          if (infinite)
            Expanded(
              child: InfiniteBoard(
                key: _boardKey,
                cells: _c.cells,
                winLine: winLine,
                lastMove: _c.lastMove?.cell,
                onCellTap: _c.tapCell,
              ),
            )
          else
            Board3x3(cells: _c.cells, winLine: winLine, onCellTap: _c.tapCell),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (infinite)
                OutlinedButton(
                  onPressed: _c.lastMove == null
                      ? null
                      : () => _boardKey.currentState?.goToLastMove(),
                  child: const Text('Về nước cuối'),
                ),
              if (!finished)
                OutlinedButton(onPressed: _resign, child: const Text('Đầu hàng')),
              if (finished && r.opponentInRoom && !r.rematchByMe)
                FilledButton(
                  onPressed: _c.requestRematch,
                  child: const Text('Chơi lại'),
                ),
              OutlinedButton(
                onPressed: () => _leave(ask: true),
                child: const Text('Rời phòng'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
