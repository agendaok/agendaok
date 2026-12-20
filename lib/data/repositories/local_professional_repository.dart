import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/professional.dart';
import 'professional_repository.dart';

class LocalProfessionalRepository implements ProfessionalRepository {
  static const _key = 'local_professionals';

  Future<List<Professional>> _readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Professional.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeAll(List<Professional> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(list.map((p) => p.toJson()).toList()));
  }

  @override
  Future<List<Professional>> getAll() async {
    final all = await _readAll();
    all.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return all;
  }

  @override
  Future<Professional> upsert(Professional p) async {
    final all = await _readAll();
    final id = p.id.isEmpty
        ? DateTime.now().microsecondsSinceEpoch.toString()
        : p.id;
    final toSave = p.copyWith(id: id);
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
  Future<void> delete(String id) async {
    final all = await _readAll();
    all.removeWhere((p) => p.id == id);
    await _writeAll(all);
  }
}