import '../../data/models/appointment.dart';
import 'time_slot.dart';

class SlotResolver {
  const SlotResolver();

  /// Slots configurados que NO estén ocupados.
  /// - [professionalId] == null  -> cualquier cita activa bloquea
  /// - [professionalId] != null  -> solo bloquea la cita de ESE profesional (Opción A)
  List<TimeSlot> availableSlots({
    required List<TimeSlot> configuredSlots,
    required String? professionalId,
    required List<Appointment> appointmentsOnDate,
  }) {
    final occupied = _occupiedSlots(
      appointmentsOnDate: appointmentsOnDate,
      professionalId: professionalId,
    );
    return configuredSlots.where((s) => !occupied.contains(s)).toList()
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
  }

  bool isFree({
    required TimeSlot slot,
    required String? professionalId,
    required List<Appointment> appointmentsOnDate,
  }) {
    final occupied = _occupiedSlots(
      appointmentsOnDate: appointmentsOnDate,
      professionalId: professionalId,
    );
    return !occupied.contains(slot);
  }

  bool hasAnyAvailability({
    required List<TimeSlot> configuredSlots,
    required String? professionalId,
    required List<Appointment> appointmentsOnDate,
  }) =>
      availableSlots(
        configuredSlots: configuredSlots,
        professionalId: professionalId,
        appointmentsOnDate: appointmentsOnDate,
      ).isNotEmpty;

  Set<TimeSlot> _occupiedSlots({
    required List<Appointment> appointmentsOnDate,
    required String? professionalId,
  }) {
    return appointmentsOnDate
        .where((a) => a.status.blocksSlot)
        .where((a) =>
            professionalId == null || a.professionalId == professionalId)
        .map((a) => a.slot)
        .toSet();
  }
}