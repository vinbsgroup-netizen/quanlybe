import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Bảng màu: xanh lá đậm làm nền chính, vàng nắng cho hành động, cam cho lỗi.
abstract final class Palette {
  static const forest = Color(0xFF14523F);
  static const leaf = Color(0xFF2E8B68);
  static const sun = Color(0xFFFFC93C);
  static const paper = Color(0xFFF3F8F1);
  static const ink = Color(0xFF17302A);
  static const muted = Color(0xFF56706A);
  static const coral = Color(0xFFC8432B);
}

const readingFont = 'Andika';

/// Thanh trạng thái và thanh điều hướng trong suốt, để màu nền của trang phủ kín màn hình.
const _clearBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
);

final darkBarIcons = _clearBars.copyWith(
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Dùng cho màn khoá có nền tối phía trên.
final lightBarIcons = _clearBars.copyWith(
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.forest,
    primary: Palette.forest,
    secondary: Palette.sun,
    onSecondary: Palette.ink,
    error: Palette.coral,
    surface: Palette.paper,
    onSurface: Palette.ink,
  );
  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontFamily: readingFont, fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: readingFont,
    scaffoldBackgroundColor: Palette.paper,
    appBarTheme: AppBarTheme(
      backgroundColor: Palette.paper,
      centerTitle: false,
      systemOverlayStyle: darkBarIcons,
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 20)),
  );
}

/// Nút hành động chính trên nền tối.
final sunButton = FilledButton.styleFrom(
  backgroundColor: Palette.sun,
  foregroundColor: Palette.ink,
  disabledBackgroundColor: Palette.sun.withValues(alpha: 0.35),
);
