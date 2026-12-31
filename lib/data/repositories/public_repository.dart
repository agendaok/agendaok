
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/scheduling/time_slot.dart';
import '../../core/utils/device_id.dart';
import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import '../models/professional.dart';
import 'firestore_appointment_lock_service.dart';

class RateLimitExceededException implements Exception {
  final Duration retryAfter;
  const RateLimitExceededException({required this.retryAfter});

  @override
  String toString() => 'Rate limit exceeded';
}

class PublicRepository {
  static const int bookingDaysAhead = 13;
  static const int maxReservationsPerHour = 2;
  static const Duration rateLimitWindow = Duration(minutes: 60);

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late final FirestoreAppointmentLockService _lockService =
      FirestoreAppointmentLockService(firestore: _db);

  Future<AppUser?> getBusiness(String ownerUid) async {
    final doc = await _db.collection('users').doc(ownerUid).get();
    if (!doc.exists) return null;
    return AppUser.fromJson({...doc.data()!, 'uid': ownerUid});
  }

  Future<List<Professional>> getActiveProfessionals(
      String ownerUid) async {
    final snap = await _db
        .collection('professionals')
        .where('ownerUid', isEqualTo: ownerUid)
        .where('active', isEqualTo: true)
        .get();

    return snap.docs
        .map((d) =>
            Professional.fromJson({...d.data(), 'id': d.id}))
        .toList()
      ..sort((a, b) => a.name
          .toLowerCase()
          .compareTo(b.name.toLowerCase()));
  }

  String _lockDateKey(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Future<List<Appointment>> getAllAppointments(
      String ownerUid) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxDate =
        today.add(const Duration(days: bookingDaysAhead));

    final todayKey = _lockDateKey(today);
    final maxKey = _lockDateKey(maxDate);

    final snap = await _db
        .collection('appointment_locks')
        .where('ownerUid', isEqualTo: ownerUid)
        .where('date', isGreaterThanOrEqualTo: todayKey)
        .where('date', isLessThanOrEqualTo: maxKey)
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
    // 1) Rate limit check (antes de crear nada).
    final deviceId = await DeviceId.get();
    await _checkRateLimit(deviceId);

    // 2) Crear la reserva.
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

    final created = await _lockService.save(
      appointment: appointment,
      ownerUid: ownerUid,
      candidateProfessionalIds: candidates,
      origin: 'public',
    );

    // 3) Registrar la reserva exitosa (solo si llegó hasta acá).
    try {
      await _recordReservation(deviceId);
    } catch (_) {
      // No crítico: si falla, la reserva ya está hecha.
    }

    return created;
  }

  Future<void> _checkRateLimit(String deviceId) async {
    final doc =
        await _db.collection('rate_limits').doc(deviceId).get();
    if (!doc.exists) return;

    final now = DateTime.now();
    final windowStart = now.subtract(rateLimitWindow);

    final attempts =
        (doc.data()!['attempts'] as List?) ?? const [];
    final recent = attempts
        .whereType<Timestamp>()
        .where((t) => t.toDate().isAfter(windowStart))
        .toList();

    if (recent.length >= maxReservationsPerHour) {
      final oldest = recent.reduce((a, b) =>
          a.toDate().isBefore(b.toDate()) ? a : b);
      final unlockAt = oldest.toDate().add(rateLimitWindow);
      final retryIn = unlockAt.difference(now);
      throw RateLimitExceededException(retryAfter: retryIn);
    }
  }

  Future<void> _recordReservation(String deviceId) async {
    final docRef = _db.collection('rate_limits').doc(deviceId);
    final now = DateTime.now();
    final windowStart = now.subtract(rateLimitWindow);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(docRef);
      final existing =
          (doc.data()?['attempts'] as List?) ?? const [];
      final recent = existing
          .whereType<Timestamp>()
          .where((t) => t.toDate().isAfter(windowStart))
          .toList()
        ..add(Timestamp.fromDate(now));

      transaction.set(docRef, {
        'attempts': recent,
        'lastReservationAt': Timestamp.fromDate(now),
      });
    });
  }
}
