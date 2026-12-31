
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'core/notifications/notification_service.dart';
import 'core/theme/theme_controller.dart';
import 'core/trial/trial_manager.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // URLs sin hash en web: /b/UID en vez de /#/b/UID
  if (kIsWeb) {
    usePathUrlStrategy();
  }

  bool firebaseOk = false;
  try {
    await Firebase.initializeApp(options: WebFirebaseOptions.forPlatform);
    firebaseOk = true;
  } catch (e) {
    debugPrint('Firebase no inicializado: $e');
  }

  if (firebaseOk && kIsWeb) {
    try {
      await FirebaseFirestore.instance.enablePersistence();
    } catch (e) {
      debugPrint('Persistencia Firestore no disponible: $e');
    }
  }

  // Inicialización de notificaciones y tareas periódicas solo en Android.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await NotificationService.initialize();
    } catch (e) {
      debugPrint('Notificaciones no inicializadas: $e');
    }
  }

  bool hasSession = false;
  try {
    if (firebaseOk && FirebaseAuth.instance.currentUser != null) {
      hasSession = true;
    }
  } catch (_) {
    hasSession = false;
  }

  if (!hasSession) {
    await TrialManager.start();
  }

  await ThemeController.instance.load();

  runApp(const AgendaOkApp());
}
