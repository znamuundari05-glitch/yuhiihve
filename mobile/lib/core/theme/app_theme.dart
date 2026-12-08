import 'package:flutter/material.dart';

/// Аппын өнгө, фонт ба хэв маяг.
///
/// Хэв маяг нь MonLok-тэй ойролцоо: сэрүүн саарал дэвсгэр, цэвэр цагаан карт,
/// сүүдэр бараг үгүй, булан нь зөөлөн, гарчиг нь бүдүүн хар.
///
/// Палитр:
///   • Цэнхэр — үндсэн үйлдэл (товч, таб, холбоос)
///   • Ногоон — "нээлттэй" төлөв
///   • Шар    — үнэлгээний од, онцлох тэмдэг
///   • Улаан  — болзоо/дурсамжит газрын тэмдэг
///
/// Контраст шалгасан (WCAG AA, 4.5:1):
///   цэнхэр/цагаан 4.83 · ногоон/цагаан 5.10 · улаан/цагаан 5.18
///   Өнгөт "tonal" pill бүрт гүн хувилбарыг нь тааруулсан (6.01 / 5.69 / 5.48).
///   ШАР нь цагаан дээр ердөө 1.62 — ТЕКСТЭД ОГТ ХЭРЭГЛЭХГҮЙ.
///   Зөвхөн дүүргэлт (од, badge) бөгөөд дээр нь хар текст (10.76).
class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Manrope';

  // --- Брэндийн өнгө (гэрэл горим) ---
  static const Color brandBlue = Color(0xFF0070DC);
  static const Color brandGreen = Color(0xFF0F7F3B);
  static const Color brandAmber = Color(0xFFFFC213);
  static const Color brandRose = Color(0xFFC9353A);

  // --- Хар горим (гэрэл горимын өнгө хар дэвсгэр дээр бүдгэрдэг) ---
  static const Color brandBlueDark = Color(0xFF6FB1F7);
  static const Color brandGreenDark = Color(0xFF5FC98A);
  static const Color brandRoseDark = Color(0xFFF08A8E);

  /// Бараан хавтан (сонгогдсон ангилал, "Шинэ жагсаалт").
  static const Color ink = Color(0xFF15171E);

  /// Гарын авлагын хуудасны дулаан цаасан дэвсгэр.
  static const Color paper = Color(0xFFFAF7F2);

  /// Профайлын өнгөт хавтангийн гүн ягаан-хөх.
  static const Color indigo = Color(0xFF2E2C6B);

  // --- Сэрүүн саармаг өнгө ---
  static const Color _lightBg = Color(0xFFF1F2F4);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _darkBg = Color(0xFF121316);
  static const Color _darkSurface = Color(0xFF1C1E22);

  /// Шар дээр тавих текст/икон — заавал бараан.
  static const Color onAmber = Color(0xFF1A1A1A);

  /// Үнэлгээний од. Зөвхөн дүүргэлтийн өнгө.
  static const Color star = brandAmber;

  /// Тухайн темд тохирох "нээлттэй" ногоон.
  static Color open(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? brandGreenDark
      : brandGreen;

  /// Карт болон товшигдох гадаргуугийн маш нимгэн сүүдэр.
  ///
  /// MonLok-ийн картууд бараг хавтгай — сүүдэр нь зөвхөн картыг дэвсгэрээс
  /// ялгах төдий. Хүчтэй сүүдэр нь жагсаалтыг бужигнуулдаг.
  static List<BoxShadow> softShadow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];
    }
    return [
      BoxShadow(
        color: const Color(0xFF1B1D22).withValues(alpha: 0.055),
        blurRadius: 10,
        offset: const Offset(0, 2),
      ),
      BoxShadow(
        color: const Color(0xFF1B1D22).withValues(alpha: 0.035),
        blurRadius: 2,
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
      onSurface: isDark ? const Color(0xFFE8E9EC) : ink,
      onSurfaceVariant: isDark
          ? const Color(0xFF9DA2AB)
          : const Color(0xFF6B7078),
      outlineVariant: isDark
          ? const Color(0xFF32353C)
          : const Color(0xFFE3E5E9),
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
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: scheme.onSurface, width: 1.4),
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
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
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
          foregroundColor: scheme.onSurface,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        side: BorderSide(color: scheme.outlineVariant),
        selectedColor: scheme.onSurface,
        checkmarkColor: scheme.surface,
        backgroundColor: scheme.surface,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: scheme.surface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: scheme.surface,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 10.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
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
        backgroundColor: scheme.onSurface,
        foregroundColor: scheme.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? _darkSurface : _lightSurface,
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

  /// Гарчиг нь шахуу (сөрөг letterSpacing), бие нь уужим мөрийн зайтай.
  static TextTheme _textTheme(ColorScheme scheme) {
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;

    TextStyle head(double size, FontWeight w, double spacing) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: w,
      letterSpacing: spacing,
      height: 1.18,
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
      headlineLarge: head(34, FontWeight.w800, -1.0),
      headlineMedium: head(28, FontWeight.w800, -0.8),
      headlineSmall: head(23, FontWeight.w800, -0.6),
      titleLarge: head(20, FontWeight.w700, -0.4),
      titleMedium: head(17, FontWeight.w700, -0.3),
      titleSmall: head(15, FontWeight.w700, -0.2),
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
