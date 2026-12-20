import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';
import 'user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('Usuario no autenticado');
    return u.uid;
  }

  @override
  Future<AppUser?> get() async {
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    return AppUser.fromJson({...doc.data()!, 'uid': _uid});
  }

  @override
  Future<void> save(AppUser user) async {
    await _db
        .collection('users')
        .doc(_uid)
        .set(user.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> clear() async {
    // No borra el doc, solo limpia campos editables.
    // El usuario de Auth se cierra aparte con FirebaseAuth.signOut()
    // (lo agregamos cuando armemos login real).
    await _db.collection('users').doc(_uid).update({
      'businessName': '',
      'whatsapp': '',
    });
  }
}