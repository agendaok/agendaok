
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ============================================================
  // IDENTIDAD VISUAL
  // ============================================================

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Encabezado permanente
  static const Color header = Color(0xFF111315);

  // Acento principal: azul grisáceo
  static const Color accent = Color(0xFF526B85);
  static const Color accentDark = Color(0xFF435A73);
  static const Color accentLight = Color(0xFF71869C);

  // ============================================================
  // MODO CLARO
  // ============================================================

  static const Color lightBackground = Color(0xFFF5F6F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFFFFFFF);

  static const Color lightBorder = Color(0xFFE5E8EC);
  static const Color lightDivider = Color(0xFFEAECF0);

  static const Color lightText = Color(0xFF171A1E);
  static const Color lightTextSecondary = Color(0xFF737C87);

  // ============================================================
  // MODO OSCURO
  // ============================================================

  static const Color darkBackground = Color(0xFF101215);
  static const Color darkSurface = Color(0xFF191D22);
  static const Color darkSurfaceElevated = Color(0xFF22272D);

  static const Color darkBorder = Color(0xFF30363E);
  static const Color darkDivider = Color(0xFF292E35);

  static const Color darkText = Color(0xFFF1F3F5);
  static const Color darkTextSecondary = Color(0xFF9AA2AC);

  // ============================================================
  // COLORES FUNCIONALES
  // ============================================================

  static const Color success = Color(0xFF54836C);
  static const Color warning = Color(0xFFB9853D);
  static const Color danger = Color(0xFFB85C5C);
  static const Color info = Color(0xFF526B85);

  // ============================================================
  // COLORES NEUTROS Y COMPATIBILIDAD
  // ============================================================

  static const Color gray = Color(0xFF89919C);
  static const Color grayLight = Color(0xFFE5E8EC);
  static const Color grayDark = Color(0xFF30363E);

  // Alias para conservar compatibilidad con los componentes
  // que actualmente utilizan los nombres anteriores.

  static const Color blue = accent;
  static const Color green = success;

  static const Color textLight = lightText;
  static const Color textDark = darkText;

  // ============================================================
  // SUPERFICIES SUAVES PARA ESTADOS
  // ============================================================

  static Color accentSoft(bool isDark) =>
      accent.withValues(alpha: isDark ? 0.20 : 0.10);

  static Color blueSoft(bool isDark) => accentSoft(isDark);

  static Color greenSoft(bool isDark) =>
      success.withValues(alpha: isDark ? 0.20 : 0.10);

  static Color warningSoft(bool isDark) =>
      warning.withValues(alpha: isDark ? 0.20 : 0.10);

  static Color dangerSoft(bool isDark) =>
      danger.withValues(alpha: isDark ? 0.20 : 0.10);

  static Color graySoft(bool isDark) =>
      gray.withValues(alpha: isDark ? 0.18 : 0.10);
}
