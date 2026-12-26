
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) {
      throw StateError('Usuario no autenticado');
    }
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _publicBusinesses =>
      _db.collection('public_businesses');

  Map<String, dynamic> _publicData(AppUser user) {
    return {
      'uid': _uid,
      'businessName': user.businessName,
      'whatsapp': user.whatsapp,
      'rubro': user.rubro.id,
      'rubroSet': user.rubroSet,
      'slotsEnabled': user.slotsEnabled,
      'professionalsEnabled': user.professionalsEnabled,
      'weeklySchedule': {
        for (final entry in user.weeklySchedule.entries)
          entry.key.toString():
              entry.value.map((slot) => slot.formatted).toList(),
      },
    };
  }

  @override
  Future<AppUser?> get() async {
    final doc = await _users.doc(_uid).get();

    if (!doc.exists) return null;

    return AppUser.fromJson({
      ...doc.data()!,
      'uid': _uid,
    });
  }

  @override
  Future<void> save(AppUser user) async {
    if (user.uid != _uid) {
      throw StateError('No podés guardar datos de otro usuario.');
    }

    final batch = _db.batch();

    batch.set(
      _users.doc(_uid),
      user.toJson(),
      SetOptions(merge: true),
    );

    batch.set(
      _publicBusinesses.doc(_uid),
      _publicData(user),
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  @override
  Future<void> clear() async {
    final batch = _db.batch();

    batch.set(
      _users.doc(_uid),
      {
        'businessName': '',
        'whatsapp': '',
      },
      SetOptions(merge: true),
    );

    batch.set(
      _publicBusinesses.doc(_uid),
      {
        'businessName': '',
        'whatsapp': '',
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }
}
