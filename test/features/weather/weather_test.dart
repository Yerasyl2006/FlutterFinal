import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qadam_events/core/api/api_client.dart';
import 'package:qadam_events/core/api/api_exception.dart';
import 'package:qadam_events/core/storage/json_store.dart';
import 'package:qadam_events/features/weather/data/http_weather_repository.dart';
import 'package:qadam_events/features/weather/domain/daily_weather.dart';
import 'package:qadam_events/features/weather/domain/geo_location.dart';
import 'package:qadam_events/features/weather/domain/weather_forecast.dart';
import 'package:qadam_events/features/weather/presentation/weather_notifier.dart';
import '../../support/harness.dart';

void main() {
  late Harness h;
  late Directory documents;
  setUp(() async {
    h = Harness();
    await h.init();
    documents = await Directory.systemTemp.createTemp('qadam-weather-test-');
  });
  tearDown(() async {
    h.dispose();
    await documents.delete(recursive: true);
  });

  Map<String, dynamic> geoFixture() => {
    'results': [
      {
        'name': 'London',
        'latitude': 51.5085,
        'longitude': -0.1257,
        'country_code': 'GB',
        'country': 'United Kingdom',
        'timezone': 'Europe/London',
      },
      {
        'name': 'London',
        'latitude': 42.9834,
        'longitude': -81.233,
        'country_code': 'CA',
        'country': 'Canada',
        'timezone': 'America/Toronto',
      },
    ],
  };

  Map<String, dynamic> forecastFixture({DateTime? base}) {
    final now = base ?? DateTime.now().toUtc();
    final start = DateTime.utc(now.year, now.month, now.day);
    return {
      'latitude': 42.98,
      'longitude': -81.23,
      'timezone': 'America/Toronto',
      'timezone_abbreviation': 'EST',
      'current': {
        'time': '${start.toIso8601String().substring(0, 10)}T12:00',
        'temperature_2m': 4.5,
        'apparent_temperature': 1.2,
        'relative_humidity_2m': 78,
        'wind_speed_10m': 14.3,
        'weather_code': 61,
      },
      'daily': {
        'time': List.generate(
          16,
          (i) =>
              start.add(Duration(days: i)).toIso8601String().substring(0, 10),
        ),
        'temperature_2m_max': List.generate(16, (i) => 7.0 + i),
        'temperature_2m_min': List.generate(16, (i) => -1.0 + i),
        'precipitation_probability_max': List.generate(16, (i) => 60),
        'weather_code': List.generate(16, (i) => 61),
      },
    };
  }

  HttpWeatherRepository repo({
    required Future<http.Response> Function(http.Request) onGeo,
    required Future<http.Response> Function(http.Request) onForecast,
  }) {
    final store = JsonStore(h.store.prefs, directory: () async => documents);
    return HttpWeatherRepository(
      ApiClient(
        MockClient(onGeo),
        host: 'geocoding-api.open-meteo.com',
        store: h.secure,
      ),
      ApiClient(
        MockClient(onForecast),
        host: 'api.open-meteo.com',
        store: h.secure,
      ),
      store,
    );
  }

  test(
    'Geocoding matches target country and caches result across restarts',
    () async {
      var geoCalls = 0;
      final first = repo(
        onGeo: (_) async {
          geoCalls++;
          return http.Response(jsonEncode(geoFixture()), 200);
        },
        onForecast: (_) async => http.Response('{}', 200),
      );
      final canada = await first.geocode(city: 'London', country: 'CA');
      expect(canada.countryCode, 'CA');
      expect(canada.timezone, 'America/Toronto');
      expect(geoCalls, 1);

      final second = repo(
        onGeo: (_) async => throw StateError('Should read from cache'),
        onForecast: (_) async => http.Response('{}', 200),
      );
      final cached = await second.geocode(city: 'London', country: 'CA');
      expect(cached.latitude, canada.latitude);
    },
  );

  test(
    'Geocoding maps empty results to NotFoundException and bad JSON to BadResponseException',
    () async {
      final emptyRepo = repo(
        onGeo: (_) async => http.Response('{"results":[]}', 200),
        onForecast: (_) async => http.Response('{}', 200),
      );
      await expectLater(
        emptyRepo.geocode(city: 'Nowhere'),
        throwsA(isA<NotFoundException>()),
      );

      final badRepo = repo(
        onGeo: (_) async => http.Response('{"results":[{"name":123}]}', 200),
        onForecast: (_) async => http.Response('{}', 200),
      );
      await expectLater(
        badRepo.geocode(city: 'Broken'),
        throwsA(isA<BadResponseException>()),
      );
    },
  );

  test(
    'Weather JSON parsing, round-trip, WMO condition mapping, and 16-day scope',
    () {
      final base = DateTime.utc(2026, 12, 11, 10);
      final parsed = WeatherForecast.fromOpenMeteo(forecastFixture(base: base));
      expect(parsed.currentTemperature, 4.5);
      expect(parsed.apparentTemperature, 1.2);
      expect(parsed.humidity, 78);
      expect(parsed.windSpeed, 14.3);
      expect(parsed.days.length, 16);
      expect(WeatherForecast.conditionLabel(0), 'Clear sky');
      expect(WeatherForecast.conditionLabel(45), 'Fog');
      expect(WeatherForecast.conditionLabel(61), 'Rain');
      expect(WeatherForecast.conditionLabel(71), 'Snow');
      expect(WeatherForecast.conditionLabel(95), 'Thunderstorm');
      expect(WeatherForecast.conditionLabel(999), 'Variable conditions');

      final round = WeatherForecast.fromJson(parsed.toJson());
      expect(round.toJson(), parsed.toJson());
      expect(
        DailyWeather.fromJson(round.days.first.toJson()).toJson(),
        round.days.first.toJson(),
      );

      expect(parsed.scopeFor(base), EventWeatherScope.today);
      expect(
        parsed.scopeFor(base.add(const Duration(days: 5))),
        EventWeatherScope.forecastDay,
      );
      expect(
        parsed.scopeFor(base.add(const Duration(days: 20))),
        EventWeatherScope.beyondHorizon,
      );
      expect(
        parsed.scopeFor(base.subtract(const Duration(days: 1))),
        EventWeatherScope.past,
      );
    },
  );

  test(
    'Weather repository caches forecast, falls back when offline, and surfaces uncached errors',
    () async {
      final online = repo(
        onGeo: (_) async => http.Response(jsonEncode(geoFixture()), 200),
        onForecast: (request) async {
          expect(request.url.queryParameters['timezone'], 'America/Toronto');
          expect(request.url.queryParameters['forecast_days'], '16');
          return http.Response(jsonEncode(forecastFixture()), 200);
        },
      );
      final fc = await online.getForecast(
        latitude: 42.9834,
        longitude: -81.233,
        timezone: 'America/Toronto',
      );
      expect(fc.stale, isFalse);
      expect(fc.days.length, 16);

      final uncachedOffline = repo(
        onGeo: (_) async => throw const SocketException('offline'),
        onForecast: (_) async => throw const SocketException('offline'),
      );
      await expectLater(
        uncachedOffline.getForecast(latitude: 10.0, longitude: 10.0),
        throwsA(isA<NoConnectionException>()),
      );
    },
  );

  test(
    'WeatherNotifier loads forecast and handles NoConnection then retry',
    () async {
      final notifier = WeatherNotifier(h.weatherRepo);
      h.weatherRepo.failNext = const NoConnectionException();
      expect(
        await notifier.loadForEvent(city: 'Almaty', country: 'KZ'),
        isFalse,
      );
      expect(notifier.error, isA<NoConnectionException>());
      expect(
        await notifier.loadForEvent(
          city: 'Almaty',
          country: 'KZ',
          timezone: 'Asia/Almaty',
        ),
        isTrue,
      );
      expect(notifier.location?.countryCode, 'KZ');
      expect(notifier.forecast?.days.length, 16);
      notifier.dispose();
    },
  );

  test('GeoLocation serializes cleanly', () {
    const g = GeoLocation(
      name: 'Almaty',
      latitude: 43.25,
      longitude: 76.92,
      countryCode: 'KZ',
      country: 'Kazakhstan',
      timezone: 'Asia/Almaty',
    );
    expect(GeoLocation.fromJson(g.toJson()).toJson(), g.toJson());
  });
}
