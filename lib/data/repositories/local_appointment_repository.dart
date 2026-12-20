import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'appointment_repository.dart';

class LocalAppointmentRepository implements AppointmentRepository {
  static const _key = 'local_appointments';

  Future<List<Appointment>> _readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeAll(List<Appointment> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(list.map((a) => a.toJson()).toList()));
  }

  @override
  Future<List<Appointment>> getByDate(DateTime date) async {
    final all = await _readAll();
    final d = DateTime(date.year, date.month, date.day);
    return all
        .where((a) => a.dateOnly == d)
        .toList()
      ..sort((a, b) => a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay));
  }

  @override
  Future<List<Appointment>> getAll() async {
    final all = await _readAll();
    all.sort((a, b) {
      final c = a.dateOnly.compareTo(b.dateOnly);
      return c != 0 ? c : a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay);
    });
    return all;
  }

  @override
  Future<Appointment> upsert(Appointment a) async {
    final all = await _readAll();
    final id = a.id.isEmpty ? _newId() : a.id;
    final toSave = a.copyWith(id: id);
    final idx = all.indexWhere((x) => x.id == id);
    if (idx >= 0) {
      all[idx] = toSave;
    } else {
      all.add(toSave);
    }
    await _writeAll(all);
    return toSave;
  }

  @override
  Future<void> updateStatus(String id, AppointmentStatus status) async {
    final all = await _readAll();
    final idx = all.indexWhere((x) => x.id == id);
    if (idx < 0) return;
    all[idx] = all[idx].copyWith(status: status);
    await _writeAll(all);
  }

  @override
  Future<void> delete(String id) async {
    final all = await _readAll();
    all.removeWhere((a) => a.id == id);
    await _writeAll(all);
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();
}