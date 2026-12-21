import 'package:shared_preferences/shared_preferences.dart';

/// Controla el modo trial de 30 minutos.
/// Se guarda en SharedPreferences, así que desinstalar/borrar datos = trial nuevo.
class TrialManager {
  TrialManager._();

  static const _keyStart = 'trial_start_ms';
  static const _duration = Duration(minutes: 30);

  /// Llamar una vez al iniciar la app si NO hay sesión Firebase.
  /// Si ya había un trial guardado, no lo pisa (idempotente).
  static Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyStart)) {
      await prefs.setInt(_keyStart, DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// Cuánto tiempo queda del trial. Si nunca arrancó, devuelve la duración
  /// completa (para no expulsar a nadie sin haber usado nada).
  static Future<Duration> remaining() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getInt(_keyStart);
    if (s == null) return _duration;
    final elapsed = DateTime.now().millisecondsSinceEpoch - s;
    final leftMs = _duration.inMilliseconds - elapsed;
    return Duration(milliseconds: leftMs);
  }

  /// true solo si el trial arrancó Y expiró.
  /// Si nunca arrancó (ej: usuario logueado), devuelve false.
  static Future<bool> isExpired() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getInt(_keyStart);
    if (s == null) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - s;
    return elapsed >= _duration.inMilliseconds;
  }

  /// Cuando el usuario compra y se loguea, se limpia el trial.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyStart);
  }
}