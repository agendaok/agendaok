import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'appointment_repository.dart';
import 'firestore_appointment_lock_service.dart';

class FirestoreAppointmentRepository implements AppointmentRepository {
  static final FirestoreAppointmentRepository _instance =
      FirestoreAppointmentRepository._();

  factory FirestoreAppointmentRepository() => _instance;

  FirestoreAppointmentRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late final FirestoreAppointmentLockService _lockService =
      FirestoreAppointmentLockService(firestore: _db);

  String get _uid {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('Usuario no autenticado');
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('appointments');

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  Future<List<Appointment>> getByDate(DateTime date) async {
    final d = DateTime(date.year, date.month, date.day);
    final dStr = d.toIso8601String();

    final snap = await _col
        .where('ownerUid', isEqualTo: _uid)
        .where('date', isEqualTo: dStr)
        .get();

    return snap.docs
        .map((doc) =>
            Appointment.fromJson({...doc.data(), 'id': doc.id}))
        .toList()
      ..sort((a, b) =>
          a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay));
  }

  @override
  Future<List<Appointment>> getAll() async {
    final snap = await _col
        .where('ownerUid', isEqualTo: _uid)
        .orderBy('date', descending: true)
        .get();

    return snap.docs
        .map((doc) =>
            Appointment.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<Appointment?> getById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Appointment.fromJson({...doc.data()!, 'id': doc.id});
  }

  @override
  Future<Appointment> upsert(Appointment a) async {
    return _lockService.save(appointment: a, ownerUid: _uid);
  }

  @override
  Future<void> updateStatus(
      String id, AppointmentStatus status) async {
    await _lockService.updateStatus(
        id: id, ownerUid: _uid, status: status);
  }

  @override
  Future<void> delete(String id) async {
    await _lockService.delete(id: id, ownerUid: _uid);
  }

  @override
  Stream<List<Appointment>> watchRecentActive({int limit = 10}) {
    final todayStr = _today().toIso8601String();

    return _col
        .where('ownerUid', isEqualTo: _uid)
        .where('status', whereIn: ['pending', 'confirmed'])
        .where('date', isGreaterThanOrEqualTo: todayStr)
        .orderBy('date')
        .orderBy('slot')
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) =>
                Appointment.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }

  @override
  Future<AppointmentPage> getPage({
    required AppointmentFilter filter,
    int limit = 10,
    String? cursor,
  }) async {
    Query<Map<String, dynamic>> query =
        _col.where('ownerUid', isEqualTo: _uid);

    List<dynamic>? startAfterValues;
    if (cursor != null && cursor.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(base64Decode(cursor)))
            as Map<String, dynamic>;
        if (decoded['date'] is String && decoded['slot'] is String) {
          startAfterValues = [
            decoded['date'] as String,
            decoded['slot'] as String,
          ];
        }
      } catch (_) {
        // Cursor inválido → arrancamos desde el principio
      }
    }

    switch (filter) {
      case AppointmentFilter.active:
        query = query
            .where('status', whereIn: ['pending', 'confirmed'])
            .orderBy('date')
            .orderBy('slot');
        break;
      case AppointmentFilter.completed:
        query = query
            .where('status', isEqualTo: 'done')
            .orderBy('date', descending: true)
            .orderBy('slot', descending: true);
        break;
      case AppointmentFilter.cancelled:
        query = query
            .where('status', isEqualTo: 'cancelled')
            .orderBy('date', descending: true)
            .orderBy('slot', descending: true);
        break;
    }

    if (startAfterValues != null) {
      query = query.startAfter(startAfterValues);
    }

    final snap = await query.limit(limit + 1).get();
    final docs = snap.docs;
    final hasMore = docs.length > limit;
    final visibleDocs = hasMore ? docs.sublist(0, limit) : docs;

    final items = visibleDocs
        .map((doc) =>
            Appointment.fromJson({...doc.data(), 'id': doc.id}))
        .toList();

    String? nextCursor;
    if (hasMore && visibleDocs.isNotEmpty) {
      final last = visibleDocs.last;
      final payload = {
        'date': last.data()['date'],
        'slot': last.data()['slot'],
      };
      nextCursor = base64Encode(utf8.encode(jsonEncode(payload)));
    }

    return AppointmentPage(
      items: items,
      hasMore: hasMore,
      cursor: nextCursor,
    );
  }

  @override
  Future<FilterCounts> countAllFilters() async {
    final results = await Future.wait([
      _col
          .where('ownerUid', isEqualTo: _uid)
          .where('status', whereIn: ['pending', 'confirmed'])
          .count()
          .get(),
      _col
          .where('ownerUid', isEqualTo: _uid)
          .where('status', isEqualTo: 'done')
          .count()
          .get(),
      _col
          .where('ownerUid', isEqualTo: _uid)
          .where('status', isEqualTo: 'cancelled')
          .count()
          .get(),
    ]);

    return FilterCounts(
      active: results[0].count ?? 0,
      completed: results[1].count ?? 0,
      cancelled: results[2].count ?? 0,
    );
  }

  @override
  Future<void> autoMarkPastAppointments() async {
    final todayStr = _today().toIso8601String();

    final snap = await _col
        .where('ownerUid', isEqualTo: _uid)
        .where('date', isLessThan: todayStr)
        .where('status', whereIn: ['pending', 'confirmed'])
        .get();

    if (snap.docs.isEmpty) return;

    final batch = _db.batch();

    for (final doc in snap.docs) {
      final status = doc.data()['status'] as String? ?? 'pending';
      final nextStatus =
          status == 'confirmed' ? 'done' : 'cancelled';
      batch.update(doc.reference, {'status': nextStatus});
    }

    await batch.commit();
  }
}