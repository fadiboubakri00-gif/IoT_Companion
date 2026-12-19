import 'package:flutter/material.dart';

/// Design tokens mirrored from `IoT_companion_frontend/style.css`
/// (Windows 7 / Aero Blue corporate IoT palette).
abstract final class AppColors {
  // Brand blues
  static const Color blueDark = Color(0xFF153C65);
  static const Color blue = Color(0xFF2B70AF);
  static const Color blueLight = Color(0xFF3C7FB1);
  static const Color blueBright = Color(0xFF4B92C9);
  static const Color blueDeep = Color(0xFF215C92);
  static const Color blueBorder = Color(0xFF1C4E7C);
  static const Color linkBlue = Color(0xFF1A568C);
  static const Color headerText = Color(0xFF1E395B);

  // Interactive & Aero highlights
  static const Color hover = Color(0xFFE5F3FB);
  static const Color active = Color(0xFFCCE8FF);
  static const Color activeBorder = Color(0xFF99D1FF);

  // Neutral surfaces & borders (light)
  static const Color background = Color(0xFFF0F2F5);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color panelBackground = Color(0xFFF0F0F0);
  static const Color headerTop = Color(0xFFF2F5F9);
  static const Color headerMid = Color(0xFFDBE4EE);
  static const Color headerBottom = Color(0xFFCAD8E6);
  static const Color loginHeaderTop = Color(0xFFDBE4EE);
  static const Color loginHeaderMid = Color(0xFFAEBDD6);
  static const Color loginHeaderDeep = Color(0xFF92A7C8);
  static const Color loginHeaderBottom = Color(0xFFBAC9DF);
  static const Color cardBorder = Color(0xFFC4D1DE);
  static const Color border = Color(0xFFD9D9D9);
  static const Color inputBorder = Color(0xFFABADB3);
  static const Color borderDark = Color(0xFF707070);

  // Text (light)
  static const Color text = Color(0xFF222222);
  static const Color textMuted = Color(0xFF555555);
  static const Color textSubtle = Color(0xFF334E68);

  // Semantic colors
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFB91C1C);
  static const Color info = Color(0xFF1D4ED8);

  // Alert banner palettes
  static const Color dangerBg = Color(0xFFFDF0ED);
  static const Color dangerBorder = Color(0xFFF8C9BE);
  static const Color dangerText = Color(0xFF8C1E14);

  static const Color infoBg = Color(0xFFE8F4FC);
  static const Color infoBorder = Color(0xFFBCE0FD);
  static const Color infoText = Color(0xFF134F7C);

  static const Color warningBg = Color(0xFFFFF8E6);
  static const Color warningBorder = Color(0xFFFBE09E);
  static const Color warningText = Color(0xFF7D5A0F);

  static const Color successBg = Color(0xFFEEF7EE);
  static const Color successBorder = Color(0xFFC3E6C3);
  static const Color successText = Color(0xFF1A621A);

  // Dark theme surfaces derived from the same Aero navy family
  static const Color darkBackground = Color(0xFF0F1926);
  static const Color darkSurface = Color(0xFF162435);
  static const Color darkSurfaceElevated = Color(0xFF1D2F45);
  static const Color darkBorder = Color(0xFF2E4763);
  static const Color darkText = Color(0xFFE6EDF5);
  static const Color darkTextMuted = Color(0xFF9DB2C9);
}

/// Application [ThemeData] definitions (light & dark) matching the web frontend.
abstract final class AppTheme {
  static const LinearGradient loginBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.blue, AppColors.blueDark],
  );

  static const LinearGradient loginHeaderGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.45, 0.50, 1.0],
    colors: [
      AppColors.loginHeaderTop,
      AppColors.loginHeaderMid,
      AppColors.loginHeaderDeep,
      AppColors.loginHeaderBottom,
    ],
  );

  static const LinearGradient topBarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.5, 1.0],
    colors: [AppColors.headerTop, AppColors.headerMid, AppColors.headerBottom],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.5, 0.51, 1.0],
    colors: [
      AppColors.blueBright,
      AppColors.blue,
      AppColors.blueDeep,
      Color(0xFF2C6EA6),
    ],
  );

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.blue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.active,
      onPrimaryContainer: AppColors.blueDark,
      secondary: AppColors.blueLight,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.hover,
      onSecondaryContainer: AppColors.headerText,
      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: AppColors.dangerBg,
      onErrorContainer: AppColors.dangerText,
      surface: AppColors.cardBackground,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      outline: AppColors.cardBorder,
      outlineVariant: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Segoe UI',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.headerMid,
        foregroundColor: AppColors.headerText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.headerText,
        ),
        shape: Border(bottom: BorderSide(color: Color(0xFF9FB3C8))),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.blueLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: const BorderSide(color: AppColors.blueBorder),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.headerText,
          minimumSize: const Size(0, 40),
          side: const BorderSide(color: AppColors.borderDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.linkBlue,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.blueBright,
      onPrimary: Colors.white,
      primaryContainer: AppColors.blueDark,
      onPrimaryContainer: AppColors.active,
      secondary: AppColors.blueLight,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.darkSurfaceElevated,
      onSecondaryContainer: AppColors.darkText,
      error: Color(0xFFEF5350),
      onError: Colors.white,
      errorContainer: Color(0xFF3E1919),
      onErrorContainer: Color(0xFFFFCFCB),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkTextMuted,
      outline: AppColors.darkBorder,
      outlineVariant: Color(0xFF22354B),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      fontFamily: 'Segoe UI',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurfaceElevated,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.darkText,
        ),
        shape: Border(bottom: BorderSide(color: AppColors.darkBorder)),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkBackground,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.blueBright, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: Color(0xFFEF5350)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: Color(0xFFEF5350), width: 1.5),
        ),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
        hintStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.darkTextMuted,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: const BorderSide(color: AppColors.blueLight),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
