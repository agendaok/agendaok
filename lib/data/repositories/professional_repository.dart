import '../models/professional.dart';

abstract class ProfessionalRepository {
  Future<List<Professional>> getAll();
  Future<Professional> upsert(Professional p);
  Future<void> delete(String id);
}