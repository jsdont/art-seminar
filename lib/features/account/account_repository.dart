import 'profile.dart';

abstract interface class AccountRepository {
  Future<bool> hasSession();
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<Profile> getProfile();
  Future<void> saveProfile(Profile profile);
  Future<String> savePhoto(String sourcePath);
}
