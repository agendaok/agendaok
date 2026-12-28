import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'core/trial/trial_manager.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseOk = false;
  try {
    await Firebase.initializeApp(options: WebFirebaseOptions.forPlatform);
    firebaseOk = true;
  } catch (e) {
    debugPrint('Firebase no inicializado: $e');
  }

  // Persistencia offline para web (en Android ya viene activa por default).
  if (firebaseOk && kIsWeb) {
    try {
      await FirebaseFirestore.instance.enablePersistence();
    } catch (e) {
      debugPrint('Persistencia Firestore no disponible: $e');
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