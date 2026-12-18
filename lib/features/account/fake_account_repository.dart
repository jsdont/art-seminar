import '../../core/api/api_exception.dart';
import '../../core/storage/profile_store.dart';
import '../../core/storage/session_store.dart';
import 'account_repository.dart';
import 'demo_account_repository.dart';
import 'profile.dart';

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({
    SessionStore? session,
    ProfileStore? profile,
    this.failure,
  }) : assert((session == null) == (profile == null)),
       _device = session != null && profile != null
           ? DemoAccountRepository(session, profile)
           : null;

  // The offline demo keeps device settings. Tests can run in memory.
  final DemoAccountRepository? _device;
  ApiException? failure;
  bool _signedIn = false;
  Profile _profile = const Profile();

  void _check() {
    final problem = failure;
    if (problem != null) throw problem;
  }

  @override
  Future<bool> hasSession() async {
    _check();
    return await _device?.hasSession() ?? _signedIn;
  }

  @override
  Future<void> signIn(String email, String password) async {
    _check();
    DemoAccountRepository.checkCredentials(email, password);
    await _device?.signIn(email, password);
    _signedIn = true;
  }

  @override
  Future<void> signOut() async {
    _check();
    await _device?.signOut();
    _signedIn = false;
  }

  @override
  Future<Profile> getProfile() async {
    _check();
    return await _device?.getProfile() ?? _profile;
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    _check();
    await _device?.saveProfile(profile);
    _profile = profile;
  }

  @override
  Future<String> savePhoto(String sourcePath) async {
    _check();
    return await _device?.savePhoto(sourcePath) ?? sourcePath;
  }
}
