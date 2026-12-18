abstract final class Env {
  static const useFakes = bool.fromEnvironment('USE_FAKES');
  static const name = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const host = 'api.artic.edu';
}
