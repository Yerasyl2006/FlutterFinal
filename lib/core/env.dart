abstract final class Env {
  static const useFakes = bool.fromEnvironment('USE_FAKES', defaultValue: true);
  static const name = String.fromEnvironment('ENV_NAME', defaultValue: 'demo');
  static const backendHost = String.fromEnvironment('BACKEND_API_HOST');
  static const backendPath = String.fromEnvironment(
    'BACKEND_API_PATH',
    defaultValue: '/api',
  );
  static const weatherHost = String.fromEnvironment(
    'WEATHER_API_HOST',
    defaultValue: 'api.open-meteo.com',
  );
  static const geocodingHost = String.fromEnvironment(
    'GEOCODING_API_HOST',
    defaultValue: 'geocoding-api.open-meteo.com',
  );
}
