import 'package:material_ui/material_ui.dart';

/// 디자인 캔버스의 색. 남색은 기록·저장·우리 직원, 청록은 활동유형 태그.
abstract final class C {
  static const bg = Color(0xFFFBFCFE);
  static const card = Color(0xFFF1F3F7);
  static const ink = Color(0xFF1F1F1F);
  static const ink2 = Color(0xFF343B47);
  static const muted = Color(0xFF5B6472);
  static const placeholder = Color(0xFF7A8494);
  static const disabled = Color(0xFFA0A8B5);
  static const line = Color(0xFFDDE2EA);
  static const rail = Color(0xFFC9D2E0);
  static const navy = Color(0xFF1F3A68);
  static const navySoft = Color(0xFFDCE6F5);
  static const navyTint = Color(0xFFE6ECF6);
  static const pressed = Color(0xFFE3E8F0);
  static const teal = Color(0xFF2C6E6A);
  static const sunday = Color(0xFFB4232C);
  static const excelGreen = Color(0xFF1E6B43);
  static const excelTint = Color(0xFFE3F1E8);
  static const dashed = Color(0xFFA9B2C0);
}

const plex = 'IBMPlexSansKR';
const fredoka = 'Fredoka';

/// 글자 크기는 가장 작아도 14, 본문 17 이상(실사용자 62세).
TextStyle t(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = C.ink,
  double? height,
  double? spacing,
}) => TextStyle(
  fontFamily: plex,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: spacing == null ? null : spacing * size,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.navy,
    primary: C.navy,
    surface: C.bg,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: plex,
    scaffoldBackgroundColor: C.bg,
    splashFactory: InkRipple.splashFactory,
    textTheme: ThemeData.light().textTheme.apply(
      fontFamily: plex,
      bodyColor: C.ink,
      displayColor: C.ink,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    datePickerTheme: const DatePickerThemeData(backgroundColor: Colors.white),
    timePickerTheme: const TimePickerThemeData(backgroundColor: Colors.white),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      contentTextStyle: t(17, color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
