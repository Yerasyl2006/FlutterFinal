class KindredCountry {
  const KindredCountry({required this.code, required this.name});
  final String code, name;

  KindredCountry copyWith({String? code, String? name}) =>
      KindredCountry(code: code ?? this.code, name: name ?? this.name);

  factory KindredCountry.fromJson(Map<String, dynamic> j) => KindredCountry(
    code: (j['code'] ?? j['country']) as String,
    name:
        (j['name'] ?? j['country_name'] ?? j['code'] ?? j['country']) as String,
  );

  Map<String, dynamic> toJson() => {'code': code, 'name': name};
}
