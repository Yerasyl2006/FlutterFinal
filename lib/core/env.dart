abstract final class Env {
  static const useFakes = bool.fromEnvironment('USE_FAKES', defaultValue: true);
  static const name = String.fromEnvironment('ENV_NAME', defaultValue: 'demo');
  static const catalogueHost = String.fromEnvironment(
    'CATALOGUE_API_HOST',
    defaultValue: 'app.ticketmaster.com',
  );
  static const catalogueKey = String.fromEnvironment('CATALOGUE_API_KEY');
  static const backendHost = String.fromEnvironment('BACKEND_API_HOST');
  static const backendPath = String.fromEnvironment(
    'BACKEND_API_PATH',
    defaultValue: '/api',
  );
}
