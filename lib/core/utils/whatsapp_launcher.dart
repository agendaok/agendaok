
import 'package:url_launcher/url_launcher.dart';

class WhatsAppLauncher {
  /// Abre WhatsApp con el número y mensaje dados.
  /// Devuelve true si se abrió, false si falló o el número es inválido.
  static Future<bool> open({
    required String phone,
    required String message,
  }) async {
    var clean = phone.replaceAll(RegExp(r'[^\d]'), '');

    if (clean.isEmpty) return false;

    // Normalización de números paraguayos.
    if (clean.startsWith('595')) {
      // Ya tiene código internacional.
    } else {
      if (clean.startsWith('0')) {
        clean = clean.substring(1);
      }
      clean = '595$clean';
    }

    if (clean.length < 11 || clean.length > 15) {
      return false;
    }

    final uri = Uri.https(
      'wa.me',
      '/$clean',
      {'text': message},
    );

    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (_) {
      // Error al abrir WhatsApp.
    }

    return false;
  }
}
