import 'daily_weather.dart';

enum EventWeatherScope { today, forecastDay, beyondHorizon, past }

class WeatherForecast {
  const WeatherForecast({
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.timezoneAbbreviation,
    required this.currentTime,
    required this.currentTemperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.days,
    required this.fetchedAt,
    this.stale = false,
  });

  final double latitude,
      longitude,
      currentTemperature,
      apparentTemperature,
      windSpeed;
  final int humidity, weatherCode;
  final String timezone, timezoneAbbreviation;
  final DateTime currentTime, fetchedAt;
  final List<DailyWeather> days;
  final bool stale;

  String get currentDateKey => currentTime.toIso8601String().substring(0, 10);

  DailyWeather? dayFor(DateTime eventDate) {
    final key = eventDate.toIso8601String().substring(0, 10);
    for (final day in days) {
      if (day.dateKey == key) return day;
    }
    return null;
  }

  EventWeatherScope scopeFor(DateTime eventDate) {
    final eventKey = eventDate.toIso8601String().substring(0, 10);
    if (eventKey == currentDateKey) return EventWeatherScope.today;
    if (eventKey.compareTo(currentDateKey) < 0) return EventWeatherScope.past;
    return dayFor(eventDate) != null
        ? EventWeatherScope.forecastDay
        : EventWeatherScope.beyondHorizon;
  }

  static String conditionLabel(int code) => switch (code) {
    0 => 'Clear sky',
    1 => 'Mainly clear',
    2 => 'Partly cloudy',
    3 => 'Overcast',
    45 || 48 => 'Fog',
    51 || 53 || 55 => 'Drizzle',
    56 || 57 => 'Freezing drizzle',
    61 || 63 || 65 => 'Rain',
    66 || 67 => 'Freezing rain',
    71 || 73 || 75 || 77 => 'Snow',
    80 || 81 || 82 => 'Rain showers',
    85 || 86 => 'Snow showers',
    95 || 96 || 99 => 'Thunderstorm',
    _ => 'Variable conditions',
  };

  WeatherForecast copyWith({bool? stale}) => WeatherForecast(
    latitude: latitude,
    longitude: longitude,
    timezone: timezone,
    timezoneAbbreviation: timezoneAbbreviation,
    currentTime: currentTime,
    currentTemperature: currentTemperature,
    apparentTemperature: apparentTemperature,
    humidity: humidity,
    windSpeed: windSpeed,
    weatherCode: weatherCode,
    days: days,
    fetchedAt: fetchedAt,
    stale: stale ?? this.stale,
  );

  factory WeatherForecast.fromOpenMeteo(
    Map<String, dynamic> j, {
    DateTime? fetchedAt,
    bool stale = false,
  }) {
    final current = j['current'] as Map<String, dynamic>;
    final daily = j['daily'] as Map<String, dynamic>;
    final times = (daily['time'] as List).cast<String>();
    final maxTemps = (daily['temperature_2m_max'] as List).cast<num?>();
    final minTemps = (daily['temperature_2m_min'] as List).cast<num?>();
    final probs =
        (daily['precipitation_probability_max'] as List?)?.cast<num?>();
    final codes = (daily['weather_code'] as List?)?.cast<num?>();
    final days = <DailyWeather>[];
    for (var i = 0; i < times.length; i++) {
      final max = maxTemps[i];
      final min = minTemps[i];
      if (max == null || min == null) continue;
      days.add(
        DailyWeather(
          date: DateTime.parse(times[i]),
          tempMax: max.toDouble(),
          tempMin: min.toDouble(),
          weatherCode: codes?[i]?.toInt() ?? 0,
          precipitationProbabilityMax: probs?[i]?.toInt(),
        ),
      );
    }
    return WeatherForecast(
      latitude: (j['latitude'] as num).toDouble(),
      longitude: (j['longitude'] as num).toDouble(),
      timezone: j['timezone'] as String? ?? 'UTC',
      timezoneAbbreviation: j['timezone_abbreviation'] as String? ?? '',
      currentTime: DateTime.parse(current['time'] as String),
      currentTemperature: (current['temperature_2m'] as num).toDouble(),
      apparentTemperature: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      days: List.unmodifiable(days),
      fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
      stale: stale,
    );
  }

  factory WeatherForecast.fromJson(Map<String, dynamic> j) => WeatherForecast(
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    timezone: j['timezone'] as String,
    timezoneAbbreviation: j['timezoneAbbreviation'] as String? ?? '',
    currentTime: DateTime.parse(j['currentTime'] as String),
    currentTemperature: (j['currentTemperature'] as num).toDouble(),
    apparentTemperature: (j['apparentTemperature'] as num).toDouble(),
    humidity: (j['humidity'] as num).toInt(),
    windSpeed: (j['windSpeed'] as num).toDouble(),
    weatherCode: (j['weatherCode'] as num).toInt(),
    days: List.unmodifiable(
      (j['days'] as List).map(
        (d) => DailyWeather.fromJson(d as Map<String, dynamic>),
      ),
    ),
    fetchedAt: DateTime.parse(j['fetchedAt'] as String),
    stale: j['stale'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'timezone': timezone,
    'timezoneAbbreviation': timezoneAbbreviation,
    'currentTime': currentTime.toIso8601String(),
    'currentTemperature': currentTemperature,
    'apparentTemperature': apparentTemperature,
    'humidity': humidity,
    'windSpeed': windSpeed,
    'weatherCode': weatherCode,
    'days': days.map((d) => d.toJson()).toList(),
    'fetchedAt': fetchedAt.toUtc().toIso8601String(),
    'stale': stale,
  };
}
