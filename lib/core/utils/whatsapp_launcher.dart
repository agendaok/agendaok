import 'package:url_launcher/url_launcher.dart';

class WhatsAppLauncher {
  /// Abre WhatsApp con el número y mensaje dados.
  /// Devuelve true si se abrió, false si falló o el número es inválido.
  static Future<bool> open({
    required String phone,
    required String message,
  }) async {
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return false;

    final uri = Uri.parse(
      'https://wa.me/$clean?text=${Uri.encodeComponent(message)}',
    );

    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // Ignoramos errores de url_launcher (ej: Windows sin navegador)
    }
    return false;
  }
}