import '../../core/api/api_exception.dart';
import '../../core/storage/profile_store.dart';
import '../../core/storage/session_store.dart';
import 'account_repository.dart';
import 'profile.dart';

class DemoAccountRepository implements AccountRepository {
  DemoAccountRepository(this._session, this._profile);

  final SessionStore _session;
  final ProfileStore _profile;

  static const email = 'guide@example.org';
  static const password = 'gallery';

  static void checkCredentials(String address, String pass) {
    if (address.trim().toLowerCase() != email || pass != password) {
      throw const UnauthorizedException();
    }
  }

  @override
  Future<bool> hasSession() => _session.hasSession();

  @override
  Future<void> signIn(String email, String password) async {
    checkCredentials(email, password);
    await _session.startDemo();
  }

  @override
  Future<void> signOut() => _session.clear();

  @override
  Future<Profile> getProfile() async {
    try {
      return Profile.fromJson(await _profile.read());
    } on FormatException catch (e) {
      throw BadResponseException('profile: ${e.message}');
    }
  }

  @override
  Future<void> saveProfile(Profile profile) => _profile.write(profile.toJson());

  @override
  Future<String> savePhoto(String sourcePath) => _profile.savePhoto(sourcePath);
}
