import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Bảng màu: xanh ngọc đậm làm màu chính, vàng nắng cho hành động của bé, đỏ san hô cho lỗi.
abstract final class Palette {
  static const forest = Color(0xFF0F4D3B);
  static const leaf = Color(0xFF1E8A63);
  static const sun = Color(0xFFFFC23D);

  /// Nền trang: trắng ngà hơi ngả xanh, để thẻ trắng nổi lên.
  static const paper = Color(0xFFF4F7F5);
  static const card = Colors.white;

  /// Nền nhạt cho nút phụ, chip đang chọn, ô số liệu.
  static const mint = Color(0xFFE3F1EA);

  /// Viền mảnh của thẻ và ô nhập.
  static const line = Color(0xFFE0E7E3);
  static const ink = Color(0xFF14231D);
  static const muted = Color(0xFF5E6E68);
  static const coral = Color(0xFFCF4636);
}

/// Chữ trong bài tập của bé.
const readingFont = 'Andika';

/// Chữ giao diện.
const uiFont = 'BeVietnamPro';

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
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Palette.forest,
        primary: Palette.forest,
        onPrimary: Colors.white,
        secondary: Palette.sun,
        onSecondary: Palette.ink,
        error: Palette.coral,
        surface: Palette.paper,
        onSurface: Palette.ink,
      ).copyWith(
        primaryContainer: Palette.mint,
        onPrimaryContainer: Palette.forest,
        secondaryContainer: Palette.mint,
        onSecondaryContainer: Palette.forest,
        onSurfaceVariant: Palette.muted,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: const Color(0xFFF0F4F2),
        surfaceContainerHigh: const Color(0xFFEAF0ED),
        surfaceContainerHighest: const Color(0xFFE3EAE6),
        outline: const Color(0xFFB7C4BE),
        outlineVariant: Palette.line,
        surfaceTint: Colors.transparent,
      );
  final radius16 = BorderRadius.circular(16);
  const label = TextStyle(fontFamily: uiFont, fontSize: 17, fontWeight: FontWeight.w600);
  ButtonStyle button({Color? background, Color? foreground}) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 54)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius16)),
    textStyle: const WidgetStatePropertyAll(label),
    elevation: const WidgetStatePropertyAll(0),
    backgroundColor: background == null ? null : WidgetStatePropertyAll(background),
    foregroundColor: foreground == null ? null : WidgetStatePropertyAll(foreground),
  );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Palette.line, width: 1.2),
  );
  final text = Typography.material2021().black.apply(
    fontFamily: uiFont,
    bodyColor: Palette.ink,
    displayColor: Palette.ink,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: uiFont,
    textTheme: text,
    scaffoldBackgroundColor: Palette.paper,
    canvasColor: Palette.paper,
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: Palette.paper,
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        fontFamily: uiFont,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
      systemOverlayStyle: darkBarIcons,
    ),
    cardTheme: CardThemeData(
      color: Palette.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Palette.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button()),
    // Nút phụ dạng nền nhạt, không viền.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(background: Palette.mint, foreground: Palette.forest).copyWith(
        side: const WidgetStatePropertyAll(BorderSide.none),
        overlayColor: WidgetStatePropertyAll(Palette.forest.withValues(alpha: 0.08)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(Palette.forest),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: uiFont, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Palette.forest,
      foregroundColor: Colors.white,
      elevation: 2,
      highlightElevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: label,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: const BorderSide(color: Palette.forest, width: 1.8),
      ),
      errorBorder: field.copyWith(borderSide: const BorderSide(color: Palette.coral, width: 1.2)),
      focusedErrorBorder: field.copyWith(
        borderSide: const BorderSide(color: Palette.coral, width: 1.8),
      ),
      labelStyle: const TextStyle(color: Palette.muted),
      helperStyle: const TextStyle(color: Palette.muted),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20),
      iconColor: Palette.forest,
      titleTextStyle: TextStyle(
        fontFamily: uiFont,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
      ),
      subtitleTextStyle: TextStyle(fontFamily: uiFont, fontSize: 14.5, color: Palette.muted),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 74,
      indicatorColor: Palette.mint,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? Palette.forest : Palette.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: uiFont,
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? Palette.forest : Palette.muted,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: const TextStyle(
        fontFamily: uiFont,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius16),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Palette.mint,
      checkmarkColor: Palette.forest,
      side: const BorderSide(color: Palette.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(
        fontFamily: uiFont,
        fontWeight: FontWeight.w500,
        color: Palette.ink,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      labelPadding: const EdgeInsets.only(left: 2, right: 6),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Palette.leaf : const Color(0xFFCAD5D0),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle: const TextStyle(fontFamily: uiFont, fontSize: 15, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Palette.forest),
  );
}

/// Nút hành động chính trên nền tối.
final sunButton = FilledButton.styleFrom(
  backgroundColor: Palette.sun,
  foregroundColor: Palette.ink,
  disabledBackgroundColor: Palette.sun.withValues(alpha: 0.35),
);

/// Biểu tượng ứng dụng, bo góc như trên màn hình chính.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.26),
      boxShadow: [
        BoxShadow(
          color: Palette.forest.withValues(alpha: 0.18),
          blurRadius: size * 0.3,
          offset: Offset(0, size * 0.08),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset('assets/images/app-icon.png', width: size, height: size),
    ),
  );
}
