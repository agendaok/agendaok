import '../models/appointment.dart';
import '../models/appointment_status.dart';

abstract class AppointmentRepository {
  Future<List<Appointment>> getByDate(DateTime date);
  Future<List<Appointment>> getAll();
  Future<Appointment> upsert(Appointment a);
  Future<void> updateStatus(String id, AppointmentStatus status);
  Future<void> delete(String id);
}