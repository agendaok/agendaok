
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

  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _prefix(Appointment a) =>
      '${a.ownerUid}_${_dateKey(a.date)}_${a.slot.formatted}';

  String _lockKey(Appointment a, String professionalId) =>
      '${_prefix(a)}_$professionalId';

  String _guardKey(Appointment a) => '${_prefix(a)}_guard';

  Future<Appointment> save({
    required Appointment appointment,
    required String ownerUid,
    List<String> candidateProfessionalIds = const [],
    String? origin,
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
      origin: origin,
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
    String? origin,
  }) async {
    final appointmentRef = _appointments.doc(appointmentId);

    return _db.runTransaction<Appointment?>((transaction) async {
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

      final oldBlocks =
          previous != null && previous.status.blocksSlot;

      final newBlocks =
          next != null && next.status.blocksSlot;

      // Leer profesionales antes de cualquier escritura.
      final candidateIds = candidateProfessionalIds.toSet().toList();

      final professionalIdsToRead = <String>{
        if (newBlocks && next!.professionalId != null)
          next.professionalId!,
        if (newBlocks && next!.professionalId == null)
          ...candidateIds,
      };

      final professionalSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final id in professionalIdsToRead) {
        professionalSnapshots[id] =
            await transaction.get(_professionals.doc(id));
      }

      final validCandidates = professionalSnapshots.entries
          .where((entry) {
            final data = entry.value.data();

            return entry.value.exists &&
                data != null &&
                data['ownerUid'] == ownerUid &&
                data['active'] == true;
          })
          .map((entry) => entry.key)
          .toList();

      if (newBlocks && next!.professionalId != null) {
        final data =
            professionalSnapshots[next.professionalId!]!.data();

        if (data == null ||
            data['ownerUid'] != ownerUid ||
            data['active'] != true) {
          throw StateError(
            'El profesional seleccionado ya no está disponible.',
          );
        }
      }

      // Preparar todos los bloqueos y coordinadores.
      final lockRefs =
          <String, DocumentReference<Map<String, dynamic>>>{};

      final guardRefs =
          <String, DocumentReference<Map<String, dynamic>>>{};

      final guardMetadata = <String, Map<String, String>>{};

      void addSlot(
        Appointment appointment, {
        required List<String> professionalIds,
        required bool includeGeneral,
      }) {
        final prefix = _prefix(appointment);

        final guardKey = '${prefix}_guard';

        guardRefs[guardKey] = _locks.doc(guardKey);

        guardMetadata[guardKey] = {
          'date': _dateKey(appointment.date),
          'slot': appointment.slot.formatted,
        };

        if (includeGeneral) {
          final key = '${prefix}_$_general';
          lockRefs[key] = _locks.doc(key);
        }

        for (final id in professionalIds) {
          final key = '${prefix}_$id';
          lockRefs[key] = _locks.doc(key);
        }
      }

      if (oldBlocks) {
        addSlot(
          previous!,
          professionalIds: [
            previous.professionalId ?? _general,
          ],
          includeGeneral: previous.professionalId != null,
        );
      }

      if (newBlocks) {
        if (next!.professionalId != null) {
          addSlot(
            next,
            professionalIds: [next.professionalId!],
            includeGeneral: true,
          );
        } else if (validCandidates.isNotEmpty) {
          addSlot(
            next,
            professionalIds: validCandidates,
            includeGeneral: true,
          );
        } else {
          addSlot(
            next,
            professionalIds: [_general],
            includeGeneral: false,
          );
        }
      }

      // Todas las lecturas de bloqueos y guards antes de escribir.
      final lockSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final entry in lockRefs.entries) {
        lockSnapshots[entry.key] =
            await transaction.get(entry.value);
      }

      final guardSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final entry in guardRefs.entries) {
        guardSnapshots[entry.key] =
            await transaction.get(entry.value);
      }

      bool isFree(String key) {
        final existing =
            lockSnapshots[key]?.data()?['appointmentId'];

        return existing == null || existing == appointmentId;
      }

      final previousLockKey = oldBlocks
          ? _lockKey(
              previous!,
              previous.professionalId ?? _general,
            )
          : null;

      // Asignación automática.
      if (newBlocks &&
          next!.professionalId == null &&
          validCandidates.isNotEmpty) {
        if (!isFree(_lockKey(next, _general))) {
          throw const SlotAlreadyBookedException();
        }

        String? selected;

        for (final id in validCandidates) {
          if (isFree(_lockKey(next, id))) {
            selected = id;
            break;
          }
        }

        if (selected == null) {
          throw const SlotAlreadyBookedException();
        }

        next = next.copyWith(professionalId: selected);
      }

      String? nextLockKey;

      if (newBlocks) {
        final professionalId = next!.professionalId ?? _general;

        nextLockKey = _lockKey(next, professionalId);

        if (professionalId != _general &&
            !isFree(_lockKey(next, _general))) {
          throw const SlotAlreadyBookedException();
        }

        if (professionalId == _general) {
          for (final id in validCandidates) {
            if (!isFree(_lockKey(next, id))) {
              throw const SlotAlreadyBookedException();
            }
          }
        }

        if (!isFree(nextLockKey)) {
          throw const SlotAlreadyBookedException();
        }
      }

      // Liberar bloqueo anterior si cambió o dejó de bloquear.
      if (previousLockKey != null &&
          previousLockKey != nextLockKey) {
        final oldRef = lockRefs[previousLockKey];

        if (oldRef != null) {
          transaction.delete(oldRef);
        }
      }

      // Crear o actualizar bloqueo nuevo.
      if (newBlocks && nextLockKey != null) {
        final nextRef = lockRefs[nextLockKey]!;

        transaction.set(nextRef, {
          'ownerUid': ownerUid,
          'date': _dateKey(next!.date),
          'slot': next.slot.formatted,
          'professionalId': next.professionalId ?? _general,
          'appointmentId': appointmentId,
        });
      }

      // Actualizar guards de los horarios afectados.
      for (final entry in guardRefs.entries) {
        final oldRevision =
            guardSnapshots[entry.key]?.data()?['revision'];

        final revision =
            oldRevision is int ? oldRevision : 0;

        transaction.set(entry.value, {
          'ownerUid': ownerUid,
          'date': guardMetadata[entry.key]!['date'],
          'slot': guardMetadata[entry.key]!['slot'],
          'revision': revision + 1,
          'lastAppointmentId': appointmentId,
        });
      }

      // Guardar o eliminar reserva.
      if (deleteAppointment) {
        transaction.delete(appointmentRef);
        return null;
      }

      if (next != null) {
        final appointmentData = {
          ...next.toJson(),
          'id': appointmentId,
          'ownerUid': ownerUid,
        };

        // Al crear una reserva pública se guarda su origen.
        // Al editar una reserva se conserva el origen existente.
        final savedOrigin =
            origin ?? appointmentSnapshot.data()?['origin'];

        if (savedOrigin != null) {
          appointmentData['origin'] = savedOrigin;
        }

        transaction.set(appointmentRef, appointmentData);
      }

      return next;
    });
  }
}
