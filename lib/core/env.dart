abstract final class Env {
  static const useFakes = bool.fromEnvironment('USE_FAKES');
  static const name = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const host = 'api.artic.edu';
  static const agendaHost = String.fromEnvironment(
    'AGENDA_HOST',
    defaultValue: '10.0.2.2:3000',
  );
  static const agendaPath = String.fromEnvironment(
    'AGENDA_PATH',
    defaultValue: '/slots',
  );
}
