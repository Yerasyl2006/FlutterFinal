class KindredCategory {
  const KindredCategory({required this.slug, required this.label});
  final String slug, label;

  KindredCategory copyWith({String? slug, String? label}) =>
      KindredCategory(slug: slug ?? this.slug, label: label ?? this.label);

  factory KindredCategory.fromJson(Map<String, dynamic> j) => KindredCategory(
    slug: (j['slug'] ?? j['id'] ?? j['category']) as String,
    label: (j['label'] ?? j['name'] ?? j['slug'] ?? j['category']) as String,
  );

  Map<String, dynamic> toJson() => {'slug': slug, 'label': label};
}
