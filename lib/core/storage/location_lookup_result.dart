enum LocationStatus { granted, denied, permanentlyDenied, unavailable }

class LocationLookupResult {
  const LocationLookupResult({
    required this.status,
    this.city = '',
    this.country = '',
    this.message,
  });

  final LocationStatus status;
  final String city;
  final String country;
  final String? message;

  bool get hasLocation => status == LocationStatus.granted && city.isNotEmpty;
}
