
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

  static const String _general = '_general';
  static const String _legacyConflict = '__legacy_conflict__';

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
    // Detectar reservas antiguas sin documento de bloqueo.
    final existingSnapshot = await _appointments
        .where('ownerUid', isEqualTo: ownerUid)
        .get();

    final existingAppointments = existingSnapshot.docs.map((doc) {
      return Appointment.fromJson({
        ...doc.data(),
        'id': doc.id,
      });
    }).toList();

    final appointmentRef = _appointments.doc(appointmentId);

    return _db.runTransaction<Appointment?>((transaction) async {
      final appointmentSnapshot =
          await transaction.get(appointmentRef);

      Appointment? previous;

      if (appointmentSnapshot.exists) {
        final data = appointmentSnapshot.data()!;

        if (data['ownerUid'] != ownerUid) {
          throw StateError('No tenés permiso para modificar esta reserva.');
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

      // Preparar todos los documentos que se deben leer.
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

      // Todas las lecturas ocurren antes de las escrituras.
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

      // Incorporar reservas anteriores que todavía no tengan bloqueo.
      for (final existing in existingAppointments) {
        if (!existing.status.blocksSlot ||
            existing.id == appointmentId) {
          continue;
        }

        final ref = _lockReference(existing);
        final map = occupancy[ref.path];

        if (map == null) continue;

        final key = _occupancyKey(existing.professionalId);
        final currentId = map[key];

        if (currentId == null) {
          map[key] = existing.id;
        } else if (currentId != existing.id) {
          map[key] = _legacyConflict;
        }
      }

      // Liberar la reserva anterior dentro de la transacción.
      if (previous != null && previous.status.blocksSlot) {
        final oldRef = _lockReference(previous);
        final oldMap = occupancy[oldRef.path];

        oldMap?.removeWhere(
          (key, value) => value == appointmentId,
        );
      }

      // Asignar un profesional cuando no hay preferencia.
      if (next != null &&
          next.status.blocksSlot &&
          next.professionalId == null &&
          candidateProfessionalIds.isNotEmpty) {
        final map = occupancy[_lockReference(next).path]!;

        String? selected;

        for (final id in candidateProfessionalIds.toSet()) {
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

      // Validar disponibilidad.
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

      // Actualizar los bloqueos.
      for (final entry in refs.entries) {
        final ref = entry.value;
        final map = occupancy[entry.key]!;

        if (map.isEmpty) {
          if (snapshots[entry.key]?.exists == true) {
            transaction.delete(ref);
          }
        } else {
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
            // Identifica la reserva modificada en esta operación.
            'lastAppointmentId': appointmentId,
          });
        }
      }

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
