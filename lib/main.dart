import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'core/trial/trial_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseOk = false;
  try {
    await Firebase.initializeApp();
    firebaseOk = true;
  } catch (e) {
    debugPrint('Firebase no inicializado: $e');
  }

  // Trial: solo si NO hay sesión Firebase
  if (firebaseOk && FirebaseAuth.instance.currentUser == null) {
    await TrialManager.start();
  }

  await ThemeController.instance.load();

  runApp(const AgendaOkApp());
}