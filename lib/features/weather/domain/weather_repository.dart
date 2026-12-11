import 'geo_location.dart';
import 'weather_forecast.dart';

abstract interface class WeatherRepository {
  Future<GeoLocation> geocode({required String city, String? country});
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
    String? timezone,
  });
}
