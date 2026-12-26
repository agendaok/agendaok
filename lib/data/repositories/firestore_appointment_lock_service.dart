
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment.dart';
import '../models/appointment_status.dart';

class SlotAlreadyBookedException implements Exception {
  const SlotAlreadyBookedException();

  @override
  String toString() => 'Este horario ya no está disponible.';
}

class FirestoreAppointmentLockService {
  FirestoreAppointmentLockService({
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _db.collection('appointments');

  CollectionReference<Map<String, dynamic>> get _locks =>
      _db.collection('appointment_locks');

  CollectionReference<Map<String, dynamic>> get _professionals =>
      _db.collection('professionals');

  static const String _general = '_general';

  Future<Appointment> save({
    required Appointment appointment,
    required String ownerUid,
    List<String> candidateProfessionalIds = const [],
  }) async {
    if (appointment.ownerUid != ownerUid) {
      throw StateError('El negocio de la reserva no coincide.');
    }

    final ref = appointment.id.isEmpty
        ? _appointments.doc()
        : _appointments.doc(appointment.id);

    final result = await _commit(
      appointmentId: ref.id,
      ownerUid: ownerUid,
      desired: appointment.copyWith(id: ref.id),
      candidateProfessionalIds: candidateProfessionalIds,
    );

    if (result == null) {
      throw StateError('No se pudo guardar la reserva.');
    }

    return result;
  }

  Future<void> updateStatus({
    required String id,
    required String ownerUid,
    required AppointmentStatus status,
  }) async {
    await _commit(
      appointmentId: id,
      ownerUid: ownerUid,
      transform: (current) => current.copyWith(status: status),
    );
  }

  Future<void> delete({
    required String id,
    required String ownerUid,
  }) async {
    await _commit(
      appointmentId: id,
      ownerUid: ownerUid,
      deleteAppointment: true,
    );
  }

  Future<Appointment?> _commit({
    required String appointmentId,
    required String ownerUid,
    Appointment? desired,
    Appointment Function(Appointment current)? transform,
    bool deleteAppointment = false,
    List<String> candidateProfessionalIds = const [],
  }) async {
    final appointmentRef = _appointments.doc(appointmentId);

    return _db.runTransaction<Appointment?>((transaction) async {
      // 1. Leer la reserva actual.
      final appointmentSnapshot =
          await transaction.get(appointmentRef);

      Appointment? previous;

      if (appointmentSnapshot.exists) {
        final data = appointmentSnapshot.data()!;

        if (data['ownerUid'] != ownerUid) {
          throw StateError(
            'No tenés permiso para modificar esta reserva.',
          );
        }

        previous = Appointment.fromJson({
          ...data,
          'id': appointmentSnapshot.id,
        });
      } else if (transform != null || deleteAppointment) {
        throw StateError('La reserva ya no existe.');
      }

      Appointment? next = desired;

      if (previous != null && transform != null) {
        next = transform(previous);
      }

      if (next != null && next.ownerUid != ownerUid) {
        throw StateError('El negocio de la reserva no coincide.');
      }

      // 2. Validar profesionales dentro de la transacción.
      final validCandidateProfessionalIds = <String>[];

      if (next != null && next.status.blocksSlot) {
        final idsToValidate = next.professionalId != null
            ? [next.professionalId!]
            : candidateProfessionalIds.toSet().toList();

        for (final id in idsToValidate) {
          final professionalSnapshot =
              await transaction.get(_professionals.doc(id));

          final data = professionalSnapshot.data();

          final isValid = professionalSnapshot.exists &&
              data != null &&
              data['ownerUid'] == ownerUid &&
              data['active'] == true;

          if (isValid) {
            validCandidateProfessionalIds.add(id);
          }
        }

        if (next.professionalId != null &&
            validCandidateProfessionalIds.isEmpty) {
          throw StateError(
            'El profesional seleccionado ya no está disponible.',
          );
        }
      }

      // 3. Preparar los documentos de bloqueo necesarios.
      final refs =
          <String, DocumentReference<Map<String, dynamic>>>{};

      if (previous != null && previous.status.blocksSlot) {
        final ref = _lockReference(previous);
        refs[ref.path] = ref;
      }

      if (next != null && next.status.blocksSlot) {
        final ref = _lockReference(next);
        refs[ref.path] = ref;
      }

      // 4. Leer todos los bloqueos antes de escribir.
      final snapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final entry in refs.entries) {
        snapshots[entry.key] = await transaction.get(entry.value);
      }

      final occupancy = <String, Map<String, String>>{};

      for (final entry in refs.entries) {
        final map = <String, String>{};
        final raw = snapshots[entry.key]?.data()?['appointments'];

        if (raw is Map) {
          for (final item in raw.entries) {
            if (item.key is String && item.value is String) {
              map[item.key as String] = item.value as String;
            }
          }
        }

        occupancy[entry.key] = map;
      }

      // 5. Liberar el bloqueo anterior de esta reserva.
      if (previous != null && previous.status.blocksSlot) {
        final oldRef = _lockReference(previous);
        final oldMap = occupancy[oldRef.path]!;

        oldMap.removeWhere(
          (key, value) => value == appointmentId,
        );
      }

      // 6. Asignar profesional si el cliente eligió
      // "Sin preferencia".
      if (next != null &&
          next.status.blocksSlot &&
          next.professionalId == null &&
          candidateProfessionalIds.isNotEmpty) {
        final map = occupancy[_lockReference(next).path]!;

        String? selected;

        for (final id in validCandidateProfessionalIds) {
          if (map.containsKey(_general)) continue;
          if (map.containsKey(id)) continue;

          selected = id;
          break;
        }

        if (selected == null) {
          throw const SlotAlreadyBookedException();
        }

        next = next.copyWith(professionalId: selected);
      }

      // 7. Comprobar y ocupar el horario.
      if (next != null && next.status.blocksSlot) {
        final map = occupancy[_lockReference(next).path]!;
        final key = _occupancyKey(next.professionalId);

        if (key == _general) {
          if (map.isNotEmpty) {
            throw const SlotAlreadyBookedException();
          }
        } else {
          if (map.containsKey(_general) || map.containsKey(key)) {
            throw const SlotAlreadyBookedException();
          }
        }

        map[key] = appointmentId;
      }

      // 8. Guardar los bloqueos, incluso cuando quedan vacíos.
      for (final entry in refs.entries) {
        final ref = entry.value;
        final map = occupancy[entry.key]!;

        final slotData = _slotDataFromRef(
          previous,
          next,
          entry.key,
        );

        transaction.set(ref, {
          'ownerUid': ownerUid,
          'date': slotData['date'],
          'slot': slotData['slot'],
          'appointments': map,
          'lastAppointmentId': appointmentId,
        });
      }

      // 9. Guardar o eliminar la reserva.
      if (deleteAppointment) {
        transaction.delete(appointmentRef);
        return null;
      }

      if (next != null) {
        transaction.set(appointmentRef, {
          ...next.toJson(),
          'ownerUid': ownerUid,
        });
      }

      return next;
    });
  }

  String _occupancyKey(String? professionalId) {
    return professionalId ?? _general;
  }

  DocumentReference<Map<String, dynamic>> _lockReference(
    Appointment appointment,
  ) {
    final lockId = '${appointment.ownerUid}_'
        '${_dateKey(appointment.date)}_'
        '${appointment.slot.formatted.replaceAll(':', '-')}';

    return _locks.doc(lockId);
  }

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Map<String, String> _slotDataFromRef(
    Appointment? previous,
    Appointment? next,
    String path,
  ) {
    final appointment = [
      previous,
      next,
    ].whereType<Appointment>().firstWhere(
      (a) => _lockReference(a).path == path,
    );

    return {
      'date': _dateKey(appointment.date),
      'slot': appointment.slot.formatted,
    };
  }
}
