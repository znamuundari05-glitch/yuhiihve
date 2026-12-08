import 'package:flutter/material.dart';

/// Аппын өнгө, фонт ба хэв маяг.
///
/// Палитр нь MonLok-ийн гурван өнгөн дээр тогтоно:
///   • Цэнхэр — үндсэн үйлдэл (товч, таб, холбоос)
///   • Ногоон — "нээлттэй" төлөв
///   • Шар    — үнэлгээний од, онцлох тэмдэг
///
/// Контраст шалгасан (WCAG AA, 4.5:1):
///   цэнхэр/цагаан 4.83 · ногоон/цагаан 5.10 · цагаан/ногоон 5.10
///   ШАР нь цагаан дээр ердөө 1.62 — ТЕКСТЭД ОГТ ХЭРЭГЛЭХГҮЙ.
///   Зөвхөн дүүргэлт (од, badge) бөгөөд дээр нь хар текст (10.76).
///
/// Дэвсгэр нь саарал биш БАГА ЗЭРЭГ ДУЛААН — cozy мэдрэмжийн үндэс.
class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Manrope';

  // --- Брэндийн өнгө (гэрэл горим) ---
  static const Color brandBlue = Color(0xFF0070DC);
  static const Color brandGreen = Color(0xFF0F7F3B);
  static const Color brandAmber = Color(0xFFFFC213);

  // --- Хар горим (гэрэл горимын өнгө хар дэвсгэр дээр бүдгэрдэг) ---
  static const Color brandBlueDark = Color(0xFF6FB1F7);
  static const Color brandGreenDark = Color(0xFF5FC98A);

  // --- Дулаан саармаг өнгө ---
  static const Color _lightBg = Color(0xFFFAF7F2); // дулаан цагаан
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _darkBg = Color(0xFF15131A); // дулаан бараан
  static const Color _darkSurface = Color(0xFF1F1C25);

  /// Шар дээр тавих текст/икон — заавал бараан.
  static const Color onAmber = Color(0xFF1A1A1A);

  /// Үнэлгээний од. Зөвхөн дүүргэлтийн өнгө.
  static const Color star = brandAmber;

  /// Тухайн темд тохирох "нээлттэй" ногоон.
  static Color open(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? brandGreenDark
      : brandGreen;

  /// Карт болон товшигдох гадаргуугийн зөөлөн сүүдэр.
  /// Хатуу хүрээний оронд сүүдэр хэрэглэх нь зөөлөн, дулаан мэдрэмж өгнө.
  static List<BoxShadow> softShadow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withValues(alpha: 0.35)
            : const Color(0xFF6B5B4A).withValues(alpha: 0.10),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: isDark
            ? Colors.black.withValues(alpha: 0.2)
            : const Color(0xFF6B5B4A).withValues(alpha: 0.05),
        blurRadius: 4,
        offset: const Offset(0, 1),
      ),
    ];
  }

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final base = ColorScheme.fromSeed(
      seedColor: brandBlue,
      brightness: brightness,
    );

    final scheme = base.copyWith(
      primary: isDark ? brandBlueDark : brandBlue,
      onPrimary: isDark ? const Color(0xFF11131A) : Colors.white,
      secondary: isDark ? brandGreenDark : brandGreen,
      onSecondary: isDark ? const Color(0xFF11131A) : Colors.white,
      tertiary: brandAmber,
      onTertiary: onAmber,
      surface: isDark ? _darkSurface : _lightSurface,
    );

    final textTheme = _textTheme(scheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: isDark ? _darkBg : _lightBg,

      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: isDark ? _darkBg : _lightBg,
        foregroundColor: scheme.onSurface,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),

      // Хүрээгүй, зөөлөн булантай — сүүдрийг виджет тус бүр нэмнэ
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        selectedColor: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.12),
        checkmarkColor: scheme.primary,
        backgroundColor: scheme.surface,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: scheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.28 : 0.12),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.4),
        thickness: 1,
        space: 1,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? _darkSurface : _lightBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  /// Гарчиг нь шахуу (сөрөг letterSpacing), бие нь уужим мөрийн зайтай —
  /// уншихад тухтай, орчин үеийн харагдац.
  static TextTheme _textTheme(ColorScheme scheme) {
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;

    TextStyle head(double size, FontWeight w, double spacing) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: w,
      letterSpacing: spacing,
      height: 1.2,
      color: onSurface,
    );

    TextStyle body(double size, FontWeight w, Color c) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: w,
      height: 1.45,
      color: c,
    );

    return TextTheme(
      headlineLarge: head(30, FontWeight.w800, -0.8),
      headlineMedium: head(26, FontWeight.w800, -0.6),
      headlineSmall: head(22, FontWeight.w800, -0.5),
      titleLarge: head(20, FontWeight.w700, -0.4),
      titleMedium: head(17, FontWeight.w700, -0.2),
      titleSmall: head(15, FontWeight.w600, -0.1),
      bodyLarge: body(16, FontWeight.w400, onSurface),
      bodyMedium: body(14.5, FontWeight.w400, onSurface),
      bodySmall: body(13, FontWeight.w400, muted),
      labelLarge: body(14, FontWeight.w600, onSurface),
      labelMedium: body(12.5, FontWeight.w600, muted),
      labelSmall: body(11.5, FontWeight.w500, muted),
    );
  }
}

/// Зай барих нэгдсэн утгууд — дэлгэц бүрт адил харагдана.
class Gap {
  const Gap._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}
