// Theme sáng/tối (T-202, FR-014 AC4: chữ và quân X/O tương phản ≥ 4.5:1).

import 'package:material_ui/material_ui.dart';

const Color _seed = Colors.indigo;

ThemeData buildAppTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: brightness),
);
