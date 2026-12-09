import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/app/app.dart';

// Test khung (phase 0): app dựng được trong ProviderScope.
// Test theo AC sẽ viết ở bước 7 (P1-B7).
void main() {
  testWidgets('app khởi động được', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TicTacToeApp()));
    expect(find.text('Tic-tac-toe'), findsOneWidget);
  });
}
