import 'package:material_ui/material_ui.dart';

/// 디자인이 정해지기 전까지 쓰는 기본 테마.
ThemeData buildTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
    useMaterial3: true,
  );
}
