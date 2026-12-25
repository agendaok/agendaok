
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'appointment_repository.dart';
import 'firestore_appointment_lock_service.dart';

class FirestoreAppointmentRepository implements AppointmentRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late final FirestoreAppointmentLockService _lockService =
      FirestoreAppointmentLockService(firestore: _db);

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) {
      throw StateError('Usuario no autenticado');
    }
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('appointments');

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
        .map((doc) => Appointment.fromJson({
              ...doc.data(),
              'id': doc.id,
            }))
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
    return _lockService.save(
      appointment: a,
      ownerUid: _uid,
    );
  }

  @override
  Future<void> updateStatus(
    String id,
    AppointmentStatus status,
  ) async {
    await _lockService.updateStatus(
      id: id,
      ownerUid: _uid,
      status: status,
    );
  }

  @override
  Future<void> delete(String id) async {
    await _lockService.delete(
      id: id,
      ownerUid: _uid,
    );
  }
}
