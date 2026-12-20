import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase puede fallar en plataformas no configuradas todavía
  // (ej: Windows sin firebase_options). Si falla, la app sigue en modo local.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase no inicializado: $e');
  }

  // Cargar preferencia de tema antes de mostrar la app
  await ThemeController.instance.load();

  runApp(const AgendaOkApp());
}