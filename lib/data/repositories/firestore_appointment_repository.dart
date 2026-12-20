import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'appointment_repository.dart';

class FirestoreAppointmentRepository implements AppointmentRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('Usuario no autenticado');
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('appointments');

  /// Trae todas las citas del usuario actual y filtra en memoria por fecha.
  /// Simple y sin índice compuesto; para MVP alcanza de sobra.
  @override
  Future<List<Appointment>> getByDate(DateTime date) async {
    final d = DateTime(date.year, date.month, date.day);
    final all = await getAll();
    return all.where((a) => a.dateOnly == d).toList();
  }

  @override
  Future<List<Appointment>> getAll() async {
    final snap = await _col.where('ownerUid', isEqualTo: _uid).get();
    return snap.docs
        .map((doc) => Appointment.fromJson({...doc.data(), 'id': doc.id}))
        .toList()
      ..sort((a, b) {
        final c = a.dateOnly.compareTo(b.dateOnly);
        return c != 0
            ? c
            : a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay);
      });
  }

  @override
  Future<Appointment> upsert(Appointment a) async {
    final doc = a.id.isEmpty ? _col.doc() : _col.doc(a.id);
    final toSave = a.copyWith(id: doc.id);
    await doc.set(
      {...toSave.toJson(), 'ownerUid': _uid},
      SetOptions(merge: true),
    );
    return toSave;
  }

  @override
  Future<void> updateStatus(String id, AppointmentStatus status) async {
    await _col.doc(id).update({'status': status.id});
  }

  @override
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}