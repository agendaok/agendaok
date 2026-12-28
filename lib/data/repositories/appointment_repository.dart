import '../models/appointment.dart';
import '../models/appointment_status.dart';

enum AppointmentFilter { active, completed, cancelled }

class AppointmentPage {
  final List<Appointment> items;
  final bool hasMore;
  final String? cursor;

  const AppointmentPage({
    required this.items,
    required this.hasMore,
    this.cursor,
  });
}

class FilterCounts {
  final int active;
  final int completed;
  final int cancelled;

  const FilterCounts({
    required this.active,
    required this.completed,
    required this.cancelled,
  });
}

abstract class AppointmentRepository {
  Future<List<Appointment>> getByDate(DateTime date);
  Future<List<Appointment>> getAll();
  Future<Appointment?> getById(String id);
  Future<Appointment> upsert(Appointment a);
  Future<void> updateStatus(String id, AppointmentStatus status);
  Future<void> delete(String id);

  /// Stream de las últimas [limit] citas activas (pending/confirmed) con
  /// fecha >= hoy, ordenadas por fecha ASC. Para el dashboard.
  Stream<List<Appointment>> watchRecentActive({int limit = 10});

  /// Página de citas filtradas por estado con cursor para paginar.
  Future<AppointmentPage> getPage({
    required AppointmentFilter filter,
    int limit = 10,
    String? cursor,
  });

  /// Cuenta citas por cada estado. Para los badges.
  Future<FilterCounts> countAllFilters();

  /// Auto-marca como "done" las citas confirmadas cuya fecha ya pasó
  /// y como "cancelled" las pendientes cuya fecha ya pasó.
  /// Corre 1×/día (el llamador debe controlar la frecuencia).
  Future<void> autoMarkPastAppointments();
}