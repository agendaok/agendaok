import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuración de Firebase SOLO para web.
/// En Android, Firebase.initializeApp() lee google-services.json automáticamente
/// y no necesita estas opciones.
class WebFirebaseOptions {
  static FirebaseOptions? get forPlatform => kIsWeb ? _web : null;

  static const FirebaseOptions _web = FirebaseOptions(
    apiKey: 'AIzaSyBrdGLrPl-I8j35E3J0FlQEDVzS2aiyYCU',
    authDomain: 'agendaok-9877f.firebaseapp.com',
    projectId: 'agendaok-9877f',
    storageBucket: 'agendaok-9877f.firebasestorage.app',
    messagingSenderId: '1037492856194',
    appId: '1:1037492856194:web:18904a2ca3b0d702f09b9b',
  );
}