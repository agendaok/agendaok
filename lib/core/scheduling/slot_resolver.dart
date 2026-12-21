import '../../data/models/app_user.dart';
import '../../data/models/appointment.dart';
import '../../data/models/professional.dart';
import 'time_slot.dart';

class SlotResolver {
  const SlotResolver();

  /// Slots configurados que NO estén ocupados.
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

  /// Slots efectivos para un profesional en un día de la semana.
  /// - Si el profesional tiene override para ese día → usa el override.
  /// - Si no → hereda el horario general del negocio.
  List<TimeSlot> effectiveSlotsForProfessional({
    required AppUser business,
    required Professional? professional,
    required int dayOfWeek,
  }) {
    if (professional != null) {
      final override = professional.weeklySchedule?[dayOfWeek];
      if (override != null) return override;
    }
    return business.weeklySchedule[dayOfWeek] ?? const [];
  }

  /// Slots disponibles "sin preferencia de profesional":
  /// un slot está disponible si AL MENOS UN profesional activo está libre
  /// (cada uno con su horario efectivo).
  List<TimeSlot> availableSlotsForAnyProfessional({
    required AppUser business,
    required List<Professional> professionals,
    required int dayOfWeek,
    required List<Appointment> appointmentsOnDate,
  }) {
    if (professionals.isEmpty) {
      final slots = business.weeklySchedule[dayOfWeek] ?? const [];
      return availableSlots(
        configuredSlots: slots,
        professionalId: null,
        appointmentsOnDate: appointmentsOnDate,
      );
    }

    final union = <TimeSlot>{};
    for (final pro in professionals) {
      final eff = effectiveSlotsForProfessional(
        business: business,
        professional: pro,
        dayOfWeek: dayOfWeek,
      );
      if (eff.isEmpty) continue;
      final avail = availableSlots(
        configuredSlots: eff,
        professionalId: pro.id,
        appointmentsOnDate: appointmentsOnDate,
      );
      union.addAll(avail);
    }
    return union.toList()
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