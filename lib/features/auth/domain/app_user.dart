class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.verified = false,
    this.photo,
  });
  final String id, name, email;
  final bool verified;
  final String? photo;
  AppUser copyWith({String? name, String? photo, bool? verified}) => AppUser(
    id: id,
    name: name ?? this.name,
    email: email,
    photo: photo ?? this.photo,
    verified: verified ?? this.verified,
  );
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as String,
    name: j['name'] as String,
    email: j['email'] as String,
    verified: j['verified'] as bool? ?? false,
    photo: j['photo'] as String?,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'verified': verified,
    'photo': photo,
  };
}
