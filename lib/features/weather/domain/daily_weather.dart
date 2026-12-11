class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.weatherCode,
    this.precipitationProbabilityMax,
  });

  final DateTime date;
  final double tempMax, tempMin;
  final int weatherCode;
  final int? precipitationProbabilityMax;

  String get dateKey => date.toIso8601String().substring(0, 10);

  DailyWeather copyWith({
    DateTime? date,
    double? tempMax,
    double? tempMin,
    int? weatherCode,
    int? precipitationProbabilityMax,
  }) => DailyWeather(
    date: date ?? this.date,
    tempMax: tempMax ?? this.tempMax,
    tempMin: tempMin ?? this.tempMin,
    weatherCode: weatherCode ?? this.weatherCode,
    precipitationProbabilityMax:
        precipitationProbabilityMax ?? this.precipitationProbabilityMax,
  );

  factory DailyWeather.fromJson(Map<String, dynamic> j) => DailyWeather(
    date: DateTime.parse(j['date'] as String),
    tempMax: (j['tempMax'] as num).toDouble(),
    tempMin: (j['tempMin'] as num).toDouble(),
    weatherCode: (j['weatherCode'] as num).toInt(),
    precipitationProbabilityMax:
        (j['precipitationProbabilityMax'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'date': dateKey,
    'tempMax': tempMax,
    'tempMin': tempMin,
    'weatherCode': weatherCode,
    'precipitationProbabilityMax': precipitationProbabilityMax,
  };
}
