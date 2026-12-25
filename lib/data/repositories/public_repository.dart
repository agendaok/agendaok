
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/scheduling/time_slot.dart';
import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import '../models/professional.dart';
import 'firestore_appointment_lock_service.dart';

class PublicRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late final FirestoreAppointmentLockService _lockService =
      FirestoreAppointmentLockService(firestore: _db);

  Future<AppUser?> getBusiness(String ownerUid) async {
    final doc = await _db.collection('users').doc(ownerUid).get();

    if (!doc.exists) return null;

    return AppUser.fromJson({
      ...doc.data()!,
      'uid': ownerUid,
    });
  }

  Future<List<Professional>> getActiveProfessionals(
    String ownerUid,
  ) async {
    final snap = await _db
        .collection('professionals')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();

    return snap.docs
        .map((d) => Professional.fromJson({
              ...d.data(),
              'id': d.id,
            }))
        .where((p) => p.active)
        .toList()
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
      );
  }

  Future<List<Appointment>> getAllAppointments(
    String ownerUid,
  ) async {
    final snap = await _db
        .collection('appointments')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();

    return snap.docs
        .map((d) => Appointment.fromJson({
              ...d.data(),
              'id': d.id,
            }))
        .toList();
  }

  Future<Appointment> createPendingAppointment({
    required String ownerUid,
    required String? professionalId,
    required String clientName,
    required String clientPhone,
    required DateTime date,
    required TimeSlot slot,
    String serviceName = '',
    String? petName,
    String? visitType,
    int? partySize,
  }) async {
    final now = DateTime.now();
    final dateOnly = DateTime(date.year, date.month, date.day);

    // Si no se eligió profesional, obtenemos candidatos activos.
    final candidates = professionalId == null
        ? (await getActiveProfessionals(ownerUid))
            .map((p) => p.id)
            .toList()
        : <String>[];

    final appointment = Appointment(
      id: '',
      ownerUid: ownerUid,
      professionalId: professionalId,
      clientName: clientName,
      clientPhone: clientPhone,
      serviceName: serviceName,
      price: 0,
      date: dateOnly,
      slot: slot,
      status: AppointmentStatus.pending,
      createdAt: now,
      expireAt: dateOnly.add(const Duration(days: 1)),
      petName: petName,
      visitType: visitType,
      partySize: partySize,
    );

    return _lockService.save(
      appointment: appointment,
      ownerUid: ownerUid,
      candidateProfessionalIds: candidates,
    );
  }
}
