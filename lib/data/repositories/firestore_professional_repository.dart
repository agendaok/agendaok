import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/professional.dart';
import 'professional_repository.dart';

class FirestoreProfessionalRepository implements ProfessionalRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('Usuario no autenticado');
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('professionals');

  @override
  Future<List<Professional>> getAll() async {
    final snap = await _col.where('ownerUid', isEqualTo: _uid).get();
    return snap.docs
        .map((doc) => Professional.fromJson({...doc.data(), 'id': doc.id}))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<Professional> upsert(Professional p) async {
    final doc = p.id.isEmpty ? _col.doc() : _col.doc(p.id);
    final toSave = p.copyWith(id: doc.id);
    await doc.set(
      {...toSave.toJson(), 'ownerUid': _uid},
      SetOptions(merge: true),
    );
    return toSave;
  }

  @override
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}