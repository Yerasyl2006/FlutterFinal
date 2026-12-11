class GeoLocation {
  const GeoLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.countryCode,
    this.country,
    this.timezone,
  });

  final String name;
  final double latitude, longitude;
  final String? countryCode, country, timezone;

  GeoLocation copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? countryCode,
    String? country,
    String? timezone,
  }) => GeoLocation(
    name: name ?? this.name,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    countryCode: countryCode ?? this.countryCode,
    country: country ?? this.country,
    timezone: timezone ?? this.timezone,
  );

  factory GeoLocation.fromJson(Map<String, dynamic> j) => GeoLocation(
    name: j['name'] as String,
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
    countryCode: j['country_code'] as String? ?? j['countryCode'] as String?,
    country: j['country'] as String?,
    timezone: j['timezone'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'countryCode': countryCode,
    'country': country,
    'timezone': timezone,
  };
}
