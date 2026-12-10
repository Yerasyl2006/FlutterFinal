class Registration {
  const Registration({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.createdAt,
    this.attended = false,
  });
  final String id, userId, eventId;
  final DateTime createdAt;
  final bool attended;
  String get payload => 'qadam:v1:$eventId:$id';
  Registration copyWith({bool? attended}) => Registration(
    id: id,
    userId: userId,
    eventId: eventId,
    createdAt: createdAt,
    attended: attended ?? this.attended,
  );
  factory Registration.fromJson(Map<String, dynamic> j) => Registration(
    id: j['id'] as String,
    userId: j['userId'] as String,
    eventId: j['eventId'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    attended: j['attended'] as bool? ?? false,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'eventId': eventId,
    'createdAt': createdAt.toIso8601String(),
    'attended': attended,
  };
}
