import '../../../core/state/feature_notifier.dart';
import '../domain/geo_location.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';

class WeatherNotifier extends FeatureNotifier {
  WeatherNotifier(this.repository);
  final WeatherRepository repository;
  GeoLocation? location;
  WeatherForecast? forecast;

  Future<bool> loadForEvent({
    required String city,
    String? country,
    String? timezone,
  }) => run(() async {
    if (city.trim().isEmpty) {
      location = null;
      forecast = null;
      return;
    }
    final geo = await repository.geocode(city: city, country: country);
    location = geo;
    forecast = await repository.getForecast(
      latitude: geo.latitude,
      longitude: geo.longitude,
      timezone: timezone ?? geo.timezone,
    );
  });
}
