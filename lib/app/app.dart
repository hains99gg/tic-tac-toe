import 'package:material_ui/material_ui.dart';

/// Widget gốc của app. Theme sáng/tối và điều hướng làm ở phase 1–2.
class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Tic-tac-toe',
      home: Scaffold(body: Center(child: Text('Tic-tac-toe'))),
    );
  }
}
