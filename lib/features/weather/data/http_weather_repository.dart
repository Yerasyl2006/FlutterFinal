import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/json_store.dart';
import '../domain/geo_location.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';

class HttpWeatherRepository implements WeatherRepository {
  HttpWeatherRepository(this.geocodingApi, this.forecastApi, this.store);
  final ApiClient geocodingApi, forecastApi;
  final JsonStore store;

  static const _geoTtl = Duration(days: 7);
  static const _forecastTtl = Duration(minutes: 30);

  String _hash(String raw) => sha256.convert(utf8.encode(raw)).toString();

  @override
  Future<GeoLocation> geocode({required String city, String? country}) async {
    final trimmed = city.trim();
    if (trimmed.isEmpty) {
      throw const ClientException('City is required for weather lookup.');
    }
    final normalizedCountry = (country ?? '').trim().toLowerCase();
    final cacheKey =
        'weather_geo_${_hash('${trimmed.toLowerCase()}|$normalizedCountry')}';
    final cached = await store.cached(cacheKey);
    if (cached is Map<String, dynamic>) {
      final savedAt = DateTime.tryParse(cached['savedAt'] as String? ?? '');
      if (savedAt != null &&
          DateTime.now().toUtc().difference(savedAt) < _geoTtl) {
        try {
          return GeoLocation.fromJson(
            cached['location'] as Map<String, dynamic>,
          );
        } on TypeError {
          // Ignore corrupted cache and fetch fresh coordinates.
        }
      }
    }
    try {
      final json =
          await geocodingApi.send(
                'GET',
                '/v1/search',
                query: {
                  'name': trimmed,
                  'count': '5',
                  'language': 'en',
                  'format': 'json',
                },
              )
              as Map<String, dynamic>;
      final results = (json['results'] as List?) ?? const [];
      if (results.isEmpty) throw const NotFoundException();
      final candidates =
          results
              .map((item) => GeoLocation.fromJson(item as Map<String, dynamic>))
              .toList();
      final selected = _matchCountry(candidates, normalizedCountry);
      await store.cache(cacheKey, {
        'savedAt': DateTime.now().toUtc().toIso8601String(),
        'location': selected.toJson(),
      });
      return selected;
    } on NoConnectionException {
      if (cached is Map<String, dynamic> &&
          cached['location'] is Map<String, dynamic>) {
        return GeoLocation.fromJson(cached['location'] as Map<String, dynamic>);
      }
      rethrow;
    } on TypeError catch (error) {
      throw BadResponseException('Geocoding field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Geocoding format: $error');
    }
  }

  GeoLocation _matchCountry(
    List<GeoLocation> candidates,
    String normalizedCountry,
  ) {
    if (normalizedCountry.isEmpty) return candidates.first;
    for (final candidate in candidates) {
      final code = (candidate.countryCode ?? '').toLowerCase();
      final name = (candidate.country ?? '').toLowerCase();
      if (code == normalizedCountry || name == normalizedCountry) {
        return candidate;
      }
    }
    return candidates.first;
  }

  @override
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
    String? timezone,
  }) async {
    final tz =
        (timezone != null && timezone.trim().isNotEmpty)
            ? timezone.trim()
            : 'auto';
    final cacheKey =
        'weather_fc_${_hash('${latitude.toStringAsFixed(3)}|${longitude.toStringAsFixed(3)}|$tz')}';
    final cached = await store.cached(cacheKey);
    if (cached is Map<String, dynamic>) {
      final savedAt = DateTime.tryParse(cached['savedAt'] as String? ?? '');
      if (savedAt != null &&
          DateTime.now().toUtc().difference(savedAt) < _forecastTtl) {
        try {
          return WeatherForecast.fromOpenMeteo(
            cached['response'] as Map<String, dynamic>,
            fetchedAt: savedAt,
          );
        } on TypeError {
          // Ignore corrupted cache and fetch fresh forecast.
        } on FormatException {
          // Ignore corrupted cache and fetch fresh forecast.
        }
      }
    }
    try {
      final json =
          await forecastApi.send(
                'GET',
                '/v1/forecast',
                query: {
                  'latitude': '$latitude',
                  'longitude': '$longitude',
                  'current':
                      'temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code',
                  'daily':
                      'temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code',
                  'timezone': tz,
                  'forecast_days': '16',
                },
              )
              as Map<String, dynamic>;
      final now = DateTime.now().toUtc();
      final forecast = WeatherForecast.fromOpenMeteo(json, fetchedAt: now);
      await store.cache(cacheKey, {
        'savedAt': now.toIso8601String(),
        'response': json,
      });
      return forecast;
    } on NoConnectionException {
      if (cached is Map<String, dynamic> &&
          cached['response'] is Map<String, dynamic>) {
        return WeatherForecast.fromOpenMeteo(
          cached['response'] as Map<String, dynamic>,
          fetchedAt: DateTime.parse(cached['savedAt'] as String),
          stale: true,
        );
      }
      rethrow;
    } on TypeError catch (error) {
      throw BadResponseException('Weather field: $error');
    } on FormatException catch (error) {
      throw BadResponseException('Weather format: $error');
    }
  }
}
