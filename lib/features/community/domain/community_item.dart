class CommunityItem {
  const CommunityItem({
    required this.id,
    required this.kind,
    required this.authorId,
    required this.author,
    required this.text,
    required this.createdAt,
    this.eventId,
    this.parentId,
    this.media,
    this.likes = const [],
    this.saves = const [],
  });
  final String id, kind, authorId, author, text;
  final DateTime createdAt;
  final String? eventId, parentId, media;
  final List<String> likes, saves;
  CommunityItem copyWith({List<String>? likes, List<String>? saves}) =>
      CommunityItem(
        id: id,
        kind: kind,
        authorId: authorId,
        author: author,
        text: text,
        createdAt: createdAt,
        eventId: eventId,
        parentId: parentId,
        media: media,
        likes: List.unmodifiable(likes ?? this.likes),
        saves: List.unmodifiable(saves ?? this.saves),
      );
  factory CommunityItem.fromJson(Map<String, dynamic> j) => CommunityItem(
    id: j['id'] as String,
    kind: j['kind'] as String,
    authorId: j['authorId'] as String,
    author: j['author'] as String,
    text: j['text'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    eventId: j['eventId'] as String?,
    parentId: j['parentId'] as String?,
    media: j['media'] as String?,
    likes: List<String>.unmodifiable(
      (j['likes'] as List? ?? []).cast<String>(),
    ),
    saves: List<String>.unmodifiable(
      (j['saves'] as List? ?? []).cast<String>(),
    ),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'authorId': authorId,
    'author': author,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
    'eventId': eventId,
    'parentId': parentId,
    'media': media,
    'likes': likes,
    'saves': saves,
  };
}
