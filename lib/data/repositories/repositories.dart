import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'appointment_repository.dart';
import 'firestore_appointment_repository.dart';
import 'firestore_professional_repository.dart';
import 'firestore_user_repository.dart';
import 'local_appointment_repository.dart';
import 'local_professional_repository.dart';
import 'local_user_repository.dart';
import 'professional_repository.dart';
import 'user_repository.dart';

/// Decide si usar los repos locales (trial) o Firebase (logueado).
class Repositories {
  static bool get isLoggedIn {
    try {
      if (Firebase.apps.isEmpty) return false;
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static AppointmentRepository appointment() => isLoggedIn
      ? FirestoreAppointmentRepository()
      : LocalAppointmentRepository();

  static ProfessionalRepository professional() => isLoggedIn
      ? FirestoreProfessionalRepository()
      : LocalProfessionalRepository();

  static UserRepository user() =>
      isLoggedIn ? FirestoreUserRepository() : LocalUserRepository();
}