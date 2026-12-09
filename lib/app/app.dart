// Flutter 3.47+ khuyên chuyển sang package material_ui; package này chưa có
// trong danh sách đã duyệt (plan §4) nên tạm giữ material.dart. Xem "Đề xuất"
// trong tasks.md.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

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
