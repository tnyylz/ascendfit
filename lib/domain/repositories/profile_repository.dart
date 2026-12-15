import '../models/user_setup.dart';

abstract class ProfileRepository {
  Future<UserSetup?> getSetup();
  Future<void> saveSetup(UserSetup setup);
}
