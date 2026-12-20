import '../models/app_user.dart';

abstract class UserRepository {
  Future<AppUser?> get();
  Future<void> save(AppUser user);
  Future<void> clear();
}