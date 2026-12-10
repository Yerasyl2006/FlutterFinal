class Venue {
  const Venue({
    required this.name,
    required this.city,
    this.address,
    this.latitude,
    this.longitude,
  });
  final String name, city;
  final String? address;
  final double? latitude, longitude;
  Venue copyWith({String? name, String? city}) => Venue(
    name: name ?? this.name,
    city: city ?? this.city,
    address: address,
    latitude: latitude,
    longitude: longitude,
  );
  factory Venue.fromJson(Map<String, dynamic> j) => Venue(
    name: j['name'] as String? ?? 'Venue to be announced',
    city: j['city'] as String? ?? '',
    address: j['address'] as String?,
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
  };
}
