import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Fondos
  static const Color white = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF0A0A0A);
  static const Color darkSurface = Color(0xFF141416);

  // Marca
  static const Color blue = Color(0xFF2563EB);
  static const Color green = Color(0xFF00E676);

  // Neutros
  static const Color gray = Color(0xFF8E8E8E);
  static const Color grayLight = Color(0xFFE5E7EB);
  static const Color grayDark = Color(0xFF2A2A2E);

  // Estados
  static const Color danger = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);

  // Texto principal
  static const Color textLight = Color(0xFF0A0A0A);
  static const Color textDark = Color(0xFFF5F5F5);

  // Tenues (fondos de chips / acentos)
  static Color blueSoft(bool isDark) =>
      blue.withValues(alpha: isDark ? 0.16 : 0.08);
  static Color greenSoft(bool isDark) =>
      green.withValues(alpha: isDark ? 0.16 : 0.12);
  static Color warningSoft(bool isDark) =>
      warning.withValues(alpha: isDark ? 0.16 : 0.10);
  static Color dangerSoft(bool isDark) =>
      danger.withValues(alpha: isDark ? 0.16 : 0.08);
  static Color graySoft(bool isDark) =>
      gray.withValues(alpha: isDark ? 0.16 : 0.10);
}