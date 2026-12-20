import 'package:shared_preferences/shared_preferences.dart';

/// Controla el modo trial de 30 minutos.
/// Se guarda en SharedPreferences, así que desinstalar/borrar datos = trial nuevo.
class TrialManager {
  TrialManager._();

  static const _keyStart = 'trial_start_ms';
  static const _duration = Duration(minutes: 30);

  /// Llamar una vez al iniciar la app si NO hay sesión Firebase.
  /// Si ya había un trial guardado, no lo pisa.
  static Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyStart)) {
      await prefs.setInt(_keyStart, DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// Cuánto tiempo queda del trial. Negativo/cero = expiró.
  static Future<Duration> remaining() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getInt(_keyStart);
    if (s == null) return Duration.zero; // no arrancado = expirado por defecto
    final elapsed = DateTime.now().millisecondsSinceEpoch - s;
    final leftMs = _duration.inMilliseconds - elapsed;
    return Duration(milliseconds: leftMs);
  }

  static Future<bool> isExpired() async {
    final r = await remaining();
    return r.inMilliseconds <= 0;
  }

  /// Cuando el usuario compra y se loguea, se limpia el trial.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyStart);
  }
}