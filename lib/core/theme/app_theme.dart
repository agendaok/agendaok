import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: AppColors.white,
        surface: AppColors.white,
        textPrimary: AppColors.textLight,
        textSecondary: AppColors.gray,
        divider: AppColors.grayLight,
        inputFill: AppColors.white,
        inputBorder: AppColors.grayLight,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        textPrimary: AppColors.textDark,
        textSecondary: AppColors.gray,
        divider: AppColors.grayDark,
        inputFill: AppColors.darkSurface,
        inputBorder: AppColors.grayDark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
    required Color inputFill,
    required Color inputBorder,
  }) {
    final isDark = brightness == Brightness.dark;

    final baseTextTheme = TextTheme(
      // Títulos — pesos fuertes, letter-spacing negativo = premium
      displaySmall: TextStyle(
        fontSize: 30, fontWeight: FontWeight.w700, color: textPrimary,
        letterSpacing: -0.8, height: 1.1,
      ),
      headlineMedium: TextStyle(
        fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary,
        letterSpacing: -0.5, height: 1.2,
      ),
      titleLarge: TextStyle(
        fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary,
        letterSpacing: -0.2, height: 1.25,
      ),
      titleMedium: TextStyle(
        fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15, color: textPrimary, height: 1.4,
      ),
      bodyMedium: TextStyle(
        fontSize: 14, color: textPrimary, height: 1.4,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5, color: textSecondary, height: 1.35,
      ),
      labelLarge: TextStyle(
        fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary,
        letterSpacing: 0.2,
      ),
      labelMedium: TextStyle(
        fontSize: 12, color: textSecondary, fontWeight: FontWeight.w500,
      ),
      labelSmall: TextStyle(
        fontSize: 11, color: textSecondary, letterSpacing: 0.3,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: AppColors.blue,
        onPrimary: AppColors.white,
        secondary: AppColors.green,
        onSecondary: AppColors.darkBackground,
        surface: surface,
        onSurface: textPrimary,
        error: AppColors.danger,
        onError: AppColors.white,
        outline: inputBorder,
        outlineVariant: divider,
        surfaceContainerHighest: isDark ? AppColors.darkSurface : AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: baseTextTheme.titleLarge,
        iconTheme: IconThemeData(color: textPrimary, size: 22),
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: divider, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: divider, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        hintStyle: const TextStyle(color: AppColors.gray, fontSize: 14),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        floatingLabelStyle:
            const TextStyle(color: AppColors.blue, fontSize: 13),
        prefixIconColor: AppColors.gray,
        suffixIconColor: AppColors.gray,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        errorStyle: const TextStyle(color: AppColors.danger, fontSize: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: AppColors.white,
          disabledBackgroundColor:
              isDark ? AppColors.darkSurface : AppColors.grayLight,
          disabledForegroundColor: AppColors.gray,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.blue,
          side: const BorderSide(color: AppColors.blue, width: 1),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.blue,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      iconTheme: IconThemeData(color: textPrimary, size: 22),
      listTileTheme: ListTileThemeData(
        iconColor: textPrimary,
        textColor: textPrimary,
        subtitleTextStyle: TextStyle(color: textSecondary, fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.textLight,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.textDark : AppColors.white, fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: baseTextTheme.titleLarge,
        contentTextStyle: baseTextTheme.bodyMedium,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.white;
          return AppColors.gray;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.blue;
          return divider;
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        extendedTextStyle: const TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.2,
        ),
      ),
      textTheme: baseTextTheme,
    );
  }
}