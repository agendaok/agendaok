import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import '../models/professional.dart';

/// Repositorio para el LINK PÚBLICO (cliente sin login).
/// Lee de Firestore directamente usando el uid del dueño.
/// Las reglas de Firestore permiten lectura pública para esto.
class PublicRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AppUser?> getBusiness(String ownerUid) async {
    final doc = await _db.collection('users').doc(ownerUid).get();
    if (!doc.exists) return null;
    return AppUser.fromJson({...doc.data()!, 'uid': ownerUid});
  }

  Future<List<Professional>> getActiveProfessionals(String ownerUid) async {
    final snap = await _db
        .collection('professionals')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();
    return snap.docs
        .map((d) => Professional.fromJson({...d.data(), 'id': d.id}))
        .where((p) => p.active)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<Appointment>> getAllAppointments(String ownerUid) async {
    final snap = await _db
        .collection('appointments')
        .where('ownerUid', isEqualTo: ownerUid)
        .get();
    return snap.docs
        .map((d) => Appointment.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<Appointment> createPendingAppointment({
    required String ownerUid,
    required String? professionalId,
    required String clientName,
    required String clientPhone,
    required DateTime date,
    required dynamic slot,
  }) async {
    final now = DateTime.now();
    final dateOnly = DateTime(date.year, date.month, date.day);

    final docRef = _db.collection('appointments').doc();
    final appointment = Appointment(
      id: docRef.id,
      ownerUid: ownerUid,
      professionalId: professionalId,
      clientName: clientName,
      clientPhone: clientPhone,
      serviceName: '',
      price: 0,
      date: dateOnly,
      slot: slot,
      durationMin: 30,
      status: AppointmentStatus.pending,
      createdAt: now,
      expireAt: dateOnly.add(const Duration(days: 1)),
    );

    await docRef.set({...appointment.toJson(), 'ownerUid': ownerUid});
    return appointment;
  }
}