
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

  static const String _general = '_general';

  Future<AppUser?> getBusiness(String ownerUid) async {
  final doc = await _db
      .collection('public_businesses')
      .doc(ownerUid)
      .get();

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

  /// Devuelve únicamente información de ocupación.
  /// Nunca descarga nombres, teléfonos ni notas de clientes.
  Future<List<Appointment>> getAllAppointments(
    String ownerUid,
  ) async {
    final snap = await _db
        .collection('appointment_locks')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();

    final appointments = <Appointment>[];

    for (final doc in snap.docs) {
      final data = doc.data();

      final dateString = data['date'] as String?;
      final slotString = data['slot'] as String?;
      final rawAppointments = data['appointments'];

      if (dateString == null ||
          slotString == null ||
          rawAppointments is! Map) {
        continue;
      }

      final date = DateTime.tryParse(dateString);
      if (date == null) continue;

      final dateOnly = DateTime(date.year, date.month, date.day);
      final slot = TimeSlot.parse(slotString);

      for (final entry in rawAppointments.entries) {
        if (entry.key is! String || entry.value is! String) {
          continue;
        }

        final professionalKey = entry.key as String;
        final appointmentId = entry.value as String;

        appointments.add(
          Appointment(
            id: appointmentId,
            ownerUid: ownerUid,
            professionalId: professionalKey == _general
                ? null
                : professionalKey,
            clientName: '',
            clientPhone: '',
            serviceName: '',
            price: 0,
            date: dateOnly,
            slot: slot,
            status: AppointmentStatus.pending,
            createdAt: dateOnly,
            expireAt: dateOnly.add(const Duration(days: 1)),
          ),
        );
      }
    }

    return appointments;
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
