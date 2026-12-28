import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'appointment_repository.dart';

class LocalAppointmentRepository implements AppointmentRepository {
  static final LocalAppointmentRepository _instance =
      LocalAppointmentRepository._();

  factory LocalAppointmentRepository() => _instance;

  LocalAppointmentRepository._();

  static const _key = 'local_appointments';

  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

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
    await prefs.setString(
        _key, jsonEncode(list.map((a) => a.toJson()).toList()));
    _changesController.add(null);
  }

  @override
  Future<List<Appointment>> getByDate(DateTime date) async {
    final all = await _readAll();
    final d = DateTime(date.year, date.month, date.day);
    return all.where((a) => a.dateOnly == d).toList()
      ..sort((a, b) =>
          a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay));
  }

  @override
  Future<List<Appointment>> getAll() async {
    final all = await _readAll();
    all.sort((a, b) {
      final c = b.dateOnly.compareTo(a.dateOnly);
      return c != 0
          ? c
          : a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay);
    });
    return all;
  }

  @override
  Future<Appointment?> getById(String id) async {
    final all = await _readAll();
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<Appointment> upsert(Appointment a) async {
    final all = await _readAll();
    final id = a.id.isEmpty
        ? DateTime.now().microsecondsSinceEpoch.toString()
        : a.id;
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
  Future<void> updateStatus(
      String id, AppointmentStatus status) async {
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

  @override
  Stream<List<Appointment>> watchRecentActive({int limit = 10}) async* {
    yield await _getRecentActive(limit);
    await for (final _ in _changesController.stream) {
      yield await _getRecentActive(limit);
    }
  }

  Future<List<Appointment>> _getRecentActive(int limit) async {
    final all = await _readAll();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final active = all
        .where((a) =>
            (a.status == AppointmentStatus.pending ||
                a.status == AppointmentStatus.confirmed) &&
            !a.dateOnly.isBefore(today))
        .toList()
      ..sort((a, b) {
        final c = a.dateOnly.compareTo(b.dateOnly);
        return c != 0
            ? c
            : a.slot.minutesOfDay.compareTo(b.slot.minutesOfDay);
      });
    return active.take(limit).toList();
  }

  @override
  Future<AppointmentPage> getPage({
    required AppointmentFilter filter,
    int limit = 10,
    String? cursor,
  }) async {
    final all = await _readAll();
    final filtered = _applyFilterAndSort(all, filter);

    int startIndex = 0;
    if (cursor != null && cursor.isNotEmpty) {
      final idx = filtered.indexWhere((a) => a.id == cursor);
      if (idx >= 0) startIndex = idx + 1;
    }

    final endIndex = (startIndex + limit).clamp(0, filtered.length);
    final pageItems = filtered.sublist(startIndex, endIndex);
    final hasMore = endIndex < filtered.length;
    final nextCursor =
        hasMore && pageItems.isNotEmpty ? pageItems.last.id : null;

    return AppointmentPage(
      items: pageItems,
      hasMore: hasMore,
      cursor: nextCursor,
    );
  }

  List<Appointment> _applyFilterAndSort(
      List<Appointment> all, AppointmentFilter filter) {
    List<Appointment> filtered;
    switch (filter) {
      case AppointmentFilter.active:
        filtered = all
            .where((a) =>
                a.status == AppointmentStatus.pending ||
                a.status == AppointmentStatus.confirmed)
            .toList()
          ..sort((a, b) {
            final c = a.dateOnly.compareTo(b.dateOnly);
            return c != 0
                ? c
                : a.slot.minutesOfDay
                    .compareTo(b.slot.minutesOfDay);
          });
        break;
      case AppointmentFilter.completed:
        filtered = all
            .where((a) => a.status == AppointmentStatus.done)
            .toList()
          ..sort((a, b) {
            final c = b.dateOnly.compareTo(a.dateOnly);
            return c != 0
                ? c
                : b.slot.minutesOfDay
                    .compareTo(a.slot.minutesOfDay);
          });
        break;
      case AppointmentFilter.cancelled:
        filtered = all
            .where((a) => a.status == AppointmentStatus.cancelled)
            .toList()
          ..sort((a, b) {
            final c = b.dateOnly.compareTo(a.dateOnly);
            return c != 0
                ? c
                : b.slot.minutesOfDay
                    .compareTo(a.slot.minutesOfDay);
          });
        break;
    }
    return filtered;
  }

  @override
  Future<FilterCounts> countAllFilters() async {
    final all = await _readAll();
    return FilterCounts(
      active: all
          .where((a) =>
              a.status == AppointmentStatus.pending ||
              a.status == AppointmentStatus.confirmed)
          .length,
      completed: all
          .where((a) => a.status == AppointmentStatus.done)
          .length,
      cancelled: all
          .where((a) => a.status == AppointmentStatus.cancelled)
          .length,
    );
  }

  @override
  Future<void> autoMarkPastAppointments() async {
    final all = await _readAll();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    bool changed = false;
    final updated = all.map((a) {
      if (a.dateOnly.isBefore(today) &&
          (a.status == AppointmentStatus.pending ||
              a.status == AppointmentStatus.confirmed)) {
        changed = true;
        return a.copyWith(
          status: a.status == AppointmentStatus.confirmed
              ? AppointmentStatus.done
              : AppointmentStatus.cancelled,
        );
      }
      return a;
    }).toList();

    if (changed) await _writeAll(updated);
  }
}