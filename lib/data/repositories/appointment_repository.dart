import '../models/appointment.dart';
import '../models/appointment_status.dart';

enum AppointmentFilter { all, today, upcoming, past }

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
  final int all;
  final int today;
  final int upcoming;
  final int past;

  const FilterCounts({
    required this.all,
    required this.today,
    required this.upcoming,
    required this.past,
  });
}

abstract class AppointmentRepository {
  Future<List<Appointment>> getByDate(DateTime date);
  Future<List<Appointment>> getAll();
  Future<Appointment?> getById(String id);
  Future<Appointment> upsert(Appointment a);
  Future<void> updateStatus(String id, AppointmentStatus status);
  Future<void> delete(String id);

  /// Stream de las últimas [limit] citas activas (pending/confirmed)
  /// ordenadas por createdAt DESC. Para el dashboard.
  Stream<List<Appointment>> watchRecentActive({int limit = 10});

  /// Página de citas filtradas con cursor para paginar.
  Future<AppointmentPage> getPage({
    required AppointmentFilter filter,
    int limit = 10,
    String? cursor,
  });

  /// Cuenta citas por cada filtro. Para los badges.
  Future<FilterCounts> countAllFilters();
}