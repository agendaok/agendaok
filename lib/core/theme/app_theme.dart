
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: AppColors.lightBackground,
        surface: AppColors.lightSurface,
        elevatedSurface: AppColors.lightSurfaceElevated,
        textPrimary: AppColors.lightText,
        textSecondary: AppColors.lightTextSecondary,
        divider: AppColors.lightDivider,
        border: AppColors.lightBorder,
        inputFill: AppColors.white,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        elevatedSurface: AppColors.darkSurfaceElevated,
        textPrimary: AppColors.darkText,
        textSecondary: AppColors.darkTextSecondary,
        divider: AppColors.darkDivider,
        border: AppColors.darkBorder,
        inputFill: AppColors.darkSurface,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color elevatedSurface,
    required Color textPrimary,
    required Color textSecondary,
    required Color divider,
    required Color border,
    required Color inputFill,
  }) {
    final isDark = brightness == Brightness.dark;

    final base = GoogleFonts.interTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    // ==========================================================
    // TIPOGRAFÍA
    // ==========================================================

    final textTheme = base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.1,
        height: 1.1,
        color: textPrimary,
      ),
      displayMedium: base.displayMedium?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        color: textPrimary,
      ),
      displaySmall: base.displaySmall?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        height: 1.15,
        color: textPrimary,
      ),
      headlineLarge: base.headlineLarge?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: textPrimary,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 23,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: textPrimary,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.25,
        color: textPrimary,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: textPrimary,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.45,
        color: textPrimary,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.4,
        color: textPrimary,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12,
        height: 1.4,
        color: textSecondary,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: textPrimary,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondary,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: textSecondary,
      ),
    );

    // ==========================================================
    // COLOR SCHEME
    // ==========================================================

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.accent,
      onPrimary: AppColors.white,
      secondary: AppColors.accentLight,
      onSecondary: AppColors.white,
      surface: surface,
      onSurface: textPrimary,
      error: AppColors.danger,
      onError: AppColors.white,
      outline: border,
      outlineVariant: divider,
      surfaceContainerHighest: elevatedSurface,
    );

    // ==========================================================
    // TEMA GENERAL
    // ==========================================================

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: background,

      textTheme: textTheme,

      // ========================================================
      // ENCABEZADO: SIEMPRE NEGRO
      // ========================================================

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.header,
        foregroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.white,
          size: 22,
        ),
        actionsIconTheme: const IconThemeData(
          color: AppColors.white,
          size: 22,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      // ========================================================
      // TARJETAS
      // ========================================================

      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: border,
            width: 1,
          ),
        ),
      ),

      // ========================================================
      // DIVISORES
      // ========================================================

      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),

      // ========================================================
      // CAMPOS DE TEXTO
      // ========================================================

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        isDense: true,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),

        hintStyle: TextStyle(
          color: textSecondary,
          fontSize: 13,
        ),

        labelStyle: TextStyle(
          color: textSecondary,
          fontSize: 13,
        ),

        floatingLabelStyle: const TextStyle(
          color: AppColors.accent,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),

        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: border,
            width: 1,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.accent,
            width: 1.5,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.danger,
            width: 1,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.danger,
            width: 1.5,
          ),
        ),

        errorStyle: const TextStyle(
          color: AppColors.danger,
          fontSize: 12,
        ),
      ),

      // ========================================================
      // BOTONES PRINCIPALES
      // ========================================================

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.white,

          disabledBackgroundColor:
              isDark ? AppColors.darkSurfaceElevated : AppColors.grayLight,

          disabledForegroundColor: textSecondary,

          elevation: 0,

          minimumSize: const Size.fromHeight(50),

          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),

          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      // ========================================================
      // BOTONES SECUNDARIOS
      // ========================================================

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,

          side: BorderSide(
            color: isDark
                ? AppColors.darkBorder
                : AppColors.lightBorder,
            width: 1,
          ),

          minimumSize: const Size.fromHeight(48),

          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),

          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ========================================================
      // BOTONES DE TEXTO
      // ========================================================

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,

          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ========================================================
      // ICONOS
      // ========================================================

      iconTheme: IconThemeData(
        color: textPrimary,
        size: 22,
      ),

      // ========================================================
      // LISTAS
      // ========================================================

      listTileTheme: ListTileThemeData(
        iconColor: textPrimary,
        textColor: textPrimary,

        subtitleTextStyle: TextStyle(
          color: textSecondary,
          fontSize: 13,
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // ========================================================
      // SNACKBARS Y AVISOS
      // ========================================================

      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF252A30),

        contentTextStyle: const TextStyle(
          color: AppColors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),

        behavior: SnackBarBehavior.floating,

        elevation: 4,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),

        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),

      // ========================================================
      // VENTANAS EMERGENTES
      // ========================================================

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: border,
            width: 1,
          ),
        ),

        titleTextStyle: textTheme.titleLarge,

        contentTextStyle: textTheme.bodyMedium,

        actionsPadding: const EdgeInsets.fromLTRB(
          20,
          8,
          20,
          20,
        ),
      ),

      // ========================================================
      // BOTTOM SHEETS
      // ========================================================

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,

        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(22),
          ),
        ),

        showDragHandle: true,
        dragHandleColor: AppColors.gray,
      ),

      // ========================================================
      // SWITCHES
      // ========================================================

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.white;
          }
          return AppColors.gray;
        }),

        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.grayLight;
        }),

        trackOutlineColor: WidgetStateProperty.all(
          Colors.transparent,
        ),
      ),

      // ========================================================
      // CHECKBOXES
      // ========================================================

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return Colors.transparent;
        }),

        checkColor: WidgetStateProperty.all(AppColors.white),

        side: BorderSide(
          color: textSecondary,
          width: 1.4,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
      ),

      // ========================================================
      // RADIO BUTTONS
      // ========================================================

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return textSecondary;
        }),
      ),

      // ========================================================
      // INDICADORES DE CARGA
      // ========================================================

      progressIndicatorTheme: ProgressIndicatorThemeData(
  color: AppColors.accent,
  linearTrackColor:
      isDark ? AppColors.darkSurfaceElevated : AppColors.grayLight,
  circularTrackColor:
      isDark ? AppColors.darkSurfaceElevated : AppColors.grayLight,
),

      // ========================================================
      // BARRA DE PROGRESO Y SELECCIÓN
      // ========================================================

      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: Color(0x40526B85),
        selectionHandleColor: AppColors.accent,
      ),

      // ========================================================
      // FLOATING ACTION BUTTON
      // ========================================================

      floatingActionButtonTheme:
          const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.white,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(16),
          ),
        ),
      ),
    );
  }
}
