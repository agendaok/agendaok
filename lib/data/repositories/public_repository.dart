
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

  // Obtiene los datos del negocio directamente desde users.
  Future<AppUser?> getBusiness(String ownerUid) async {
    final doc = await _db
        .collection('users')
        .doc(ownerUid)
        .get();

    if (!doc.exists) return null;

    return AppUser.fromJson({
      ...doc.data()!,
      'uid': ownerUid,
    });
  }

  // Obtiene los profesionales activos del negocio.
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

  /// Devuelve solamente información de ocupación.
  /// Incluye reservas generales y reservas por profesional.
  Future<List<Appointment>> getAllAppointments(
    String ownerUid,
  ) async {
    final snap = await _db
        .collection('appointment_locks')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();

    final appointments = <Appointment>[];
    final seen = <String>{};

    for (final doc in snap.docs) {
      final data = doc.data();

      final dateString = data['date'] as String?;
      final slotString = data['slot'] as String?;
      final appointmentId = data['appointmentId'] as String?;
      final lockProfessionalId =
          data['professionalId'] as String?;

      if (dateString == null ||
          slotString == null ||
          appointmentId == null ||
          lockProfessionalId == null ||
          !seen.add(appointmentId)) {
        continue;
      }

      final date = DateTime.tryParse(dateString);
      if (date == null) continue;

      final status = AppointmentStatus.fromId(
        data['status'] as String? ?? 'pending',
      );

      if (!status.blocksSlot) continue;

      appointments.add(
        Appointment(
          id: appointmentId,
          ownerUid: ownerUid,
          professionalId: lockProfessionalId == '_general'
              ? null
              : lockProfessionalId,
          clientName: '',
          clientPhone: '',
          serviceName: '',
          price: 0,
          date: DateTime(date.year, date.month, date.day),
          slot: TimeSlot.parse(slotString),
          status: status,
          createdAt: date,
          expireAt: date.add(const Duration(days: 1)),
        ),
      );
    }

    return appointments;
  }

  // Crea una reserva pendiente desde la página pública.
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
