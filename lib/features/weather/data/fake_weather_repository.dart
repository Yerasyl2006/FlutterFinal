import '../../../core/api/api_exception.dart';
import '../domain/daily_weather.dart';
import '../domain/geo_location.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';

class FakeWeatherRepository implements WeatherRepository {
  ApiException? failNext;
  Duration delay = Duration.zero;

  void _check() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<GeoLocation> geocode({required String city, String? country}) async {
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    _check();
    if (city.trim().isEmpty) {
      throw const ClientException('City is required for weather lookup.');
    }
    return switch (city.toLowerCase()) {
      'almaty' => const GeoLocation(
        name: 'Almaty',
        latitude: 43.2567,
        longitude: 76.9286,
        countryCode: 'KZ',
        country: 'Kazakhstan',
        timezone: 'Asia/Almaty',
      ),
      'lagos' => const GeoLocation(
        name: 'Lagos',
        latitude: 6.4541,
        longitude: 3.3947,
        countryCode: 'NG',
        country: 'Nigeria',
        timezone: 'Africa/Lagos',
      ),
      _ => GeoLocation(
        name: city,
        latitude: 51.5072,
        longitude: -0.1276,
        countryCode: country ?? 'GB',
        country: country ?? 'United Kingdom',
        timezone: 'Europe/London',
      ),
    };
  }

  @override
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
    String? timezone,
  }) async {
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    _check();
    final today = DateTime.now().toUtc();
    final baseDay = DateTime.utc(today.year, today.month, today.day);
    final days = List<DailyWeather>.generate(
      16,
      (i) => DailyWeather(
        date: baseDay.add(Duration(days: i)),
        tempMax: 22.0 + (i % 4),
        tempMin: 12.0 + (i % 3),
        weatherCode: i.isEven ? 1 : 2,
        precipitationProbabilityMax: 10 + (i * 5) % 45,
      ),
    );
    return WeatherForecast(
      latitude: latitude,
      longitude: longitude,
      timezone: timezone ?? 'UTC',
      timezoneAbbreviation: 'LOCAL',
      currentTime: today,
      currentTemperature: 19.5,
      apparentTemperature: 18.8,
      humidity: 54,
      windSpeed: 11.2,
      weatherCode: 1,
      days: List.unmodifiable(days),
      fetchedAt: today,
    );
  }
}
