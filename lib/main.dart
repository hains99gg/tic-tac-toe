import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // NFR-009: chỉ màn dọc.
  await SystemChrome.setPreferredOrientations(kSupportedOrientations);
  final container = ProviderContainer();
  // Nạp sẵn âm thanh khi mở app (T-205), không chờ.
  final output = container.read(soundOutputProvider);
  if (output is AudioSoundPlayer) output.warmUp();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TicTacToeApp(),
    ),
  );
}
