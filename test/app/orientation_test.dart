// Phase 1 — khoá màn dọc từ code Dart (contracts/game-core-api.md §7).
// Yêu cầu: NFR-009.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/app/app.dart';
import 'package:tic_tac_toe/main.dart' as app;

void main() {
  test('test_NFR_009_kSupportedOrientations_chi_portraitUp', () {
    expect(kSupportedOrientations, const [DeviceOrientation.portraitUp]);
  });

  testWidgets('test_NFR_009_main_goi_setPreferredOrientations_chi_portraitUp', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await app.main();
    await tester.pumpAndSettle();

    final orientationCalls = calls
        .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
        .toList();
    expect(orientationCalls, hasLength(1));
    expect(orientationCalls.single.arguments, ['DeviceOrientation.portraitUp']);
  });
}
