class Collection {
  final String id;
  final String name;
  final String icon;
  final String? coverImage;
  final DateTime createdAt;

  Collection({
    required this.id,
    required this.name,
    this.icon = 'bookmark',
    this.coverImage,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'coverImage': coverImage,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Collection.fromJson(Map<String, dynamic> json) => Collection(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: json['icon'] as String? ?? 'bookmark',
        coverImage: json['coverImage'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Collection copyWith({
    String? id,
    String? name,
    String? icon,
    String? coverImage,
    DateTime? createdAt,
  }) =>
      Collection(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        coverImage: coverImage ?? this.coverImage,
        createdAt: createdAt ?? this.createdAt,
      );
}
