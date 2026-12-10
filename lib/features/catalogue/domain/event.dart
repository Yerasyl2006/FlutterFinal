import 'venue.dart';

class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.startAt,
    required this.endAt,
    required this.venue,
    this.format = 'Offline',
    this.price = 0,
    this.currency = 'KZT',
    this.priceKnown = true,
    this.capacity,
    this.cover,
    this.url,
    this.ownerId = '',
    this.organizer = 'Qadam community',
    this.contactEmail = '',
    this.tags = const [],
    this.status = 'published',
    this.archived = false,
    this.source = 'personal',
  });
  final String id,
      title,
      description,
      category,
      format,
      ownerId,
      organizer,
      status,
      source,
      contactEmail;
  final DateTime startAt, endAt;
  final Venue venue;
  final double price;
  final String currency;
  final bool priceKnown;
  final int? capacity;
  final String? cover, url;
  final List<String> tags;
  final bool archived;
  bool get upcoming => startAt.isAfter(DateTime.now());
  bool get published => status == 'published' && !archived;
  String get priceLabel =>
      !priceKnown
          ? 'See event pricing'
          : price == 0
          ? 'Free entry'
          : '${price.toStringAsFixed(0)} $currency';
  Event copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    DateTime? startAt,
    DateTime? endAt,
    Venue? venue,
    String? format,
    double? price,
    int? capacity,
    String? cover,
    String? url,
    List<String>? tags,
    bool? archived,
    String? status,
  }) => Event(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    startAt: startAt ?? this.startAt,
    endAt: endAt ?? this.endAt,
    venue: venue ?? this.venue,
    format: format ?? this.format,
    price: price ?? this.price,
    currency: currency,
    priceKnown: priceKnown,
    capacity: capacity ?? this.capacity,
    cover: cover ?? this.cover,
    url: url ?? this.url,
    tags: List.unmodifiable(tags ?? this.tags),
    archived: archived ?? this.archived,
    status: status ?? this.status,
    ownerId: ownerId,
    organizer: organizer,
    contactEmail: contactEmail,
    source: source,
  );
  factory Event.fromJson(Map<String, dynamic> j) => Event(
    id: j['id'] as String,
    title: j['title'] as String,
    description: j['description'] as String,
    category: j['category'] as String,
    startAt: DateTime.parse(j['startAt'] as String),
    endAt: DateTime.parse(j['endAt'] as String),
    venue: Venue.fromJson(j['venue'] as Map<String, dynamic>),
    format: j['format'] as String? ?? 'Offline',
    price: (j['price'] as num?)?.toDouble() ?? 0,
    currency: j['currency'] as String? ?? 'KZT',
    priceKnown: j['priceKnown'] as bool? ?? true,
    capacity: (j['capacity'] as num?)?.toInt(),
    cover: j['cover'] as String?,
    url: j['url'] as String?,
    ownerId: j['ownerId'] as String? ?? '',
    organizer: j['organizer'] as String? ?? 'Organizer',
    contactEmail: j['contactEmail'] as String? ?? '',
    tags: List<String>.unmodifiable((j['tags'] as List?)?.cast<String>() ?? []),
    status: j['status'] as String? ?? 'pending',
    archived: j['archived'] as bool? ?? false,
    source: j['source'] as String? ?? 'personal',
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'startAt': startAt.toUtc().toIso8601String(),
    'endAt': endAt.toUtc().toIso8601String(),
    'venue': venue.toJson(),
    'format': format,
    'price': price,
    'currency': currency,
    'priceKnown': priceKnown,
    'capacity': capacity,
    'cover': cover,
    'url': url,
    'ownerId': ownerId,
    'organizer': organizer,
    'contactEmail': contactEmail,
    'tags': tags,
    'status': status,
    'archived': archived,
    'source': source,
  };
}
