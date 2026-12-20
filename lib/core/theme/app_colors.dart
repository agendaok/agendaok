import 'package:flutter/material.dart';

/// Paleta oficial de AGENDA OK.
///
/// - Blanco / negro oscuro: fondos
/// - Gris #8E8E8E: textos secundarios, fechas, placeholders,
///   iconos inactivos y divisores suaves
/// - Azul #2563EB: color de acción principal
/// - Verde #00E676: acciones secundarias / éxito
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
  static const Color gray = Color(0xFF8E8E8E); // textos secundarios, placeholders
  static const Color grayLight = Color(0xFFE5E7EB); // divisores en claro
  static const Color grayDark = Color(0xFF2A2A2E); // divisores en oscuro

  // Estados
  static const Color danger = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);

  // Texto principal según modo
  static const Color textLight = Color(0xFF0A0A0A);
  static const Color textDark = Color(0xFFF5F5F5);
}