class Venue {
  const Venue({
    required this.name,
    required this.city,
    this.address,
    this.region,
    this.country,
    this.countryName,
    this.latitude,
    this.longitude,
  });
  final String name, city;
  final String? address, region, country, countryName;
  final double? latitude, longitude;

  String get locationLabel => [
    city,
    countryName ?? country ?? '',
  ].where((part) => part.isNotEmpty).join(', ');

  Venue copyWith({
    String? name,
    String? city,
    String? address,
    String? region,
    String? country,
    String? countryName,
  }) => Venue(
    name: name ?? this.name,
    city: city ?? this.city,
    address: address ?? this.address,
    region: region ?? this.region,
    country: country ?? this.country,
    countryName: countryName ?? this.countryName,
    latitude: latitude,
    longitude: longitude,
  );

  factory Venue.fromJson(Map<String, dynamic> j) => Venue(
    name: j['name'] as String? ?? 'Venue to be announced',
    city: j['city'] as String? ?? '',
    address: j['address'] as String?,
    region: j['region'] as String?,
    country: j['country'] as String?,
    countryName: j['countryName'] as String?,
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city,
    'address': address,
    'region': region,
    'country': country,
    'countryName': countryName,
    'latitude': latitude,
    'longitude': longitude,
  };
}
