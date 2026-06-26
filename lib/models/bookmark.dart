enum BookmarkType { link, text, screenshot }

class Bookmark {
  final String id;
  final String collectionId;
  final BookmarkType type;
  final String title;
  final String? url;
  final String? notes;
  final String? imageUrl;
  final String? faviconUrl;
  final String? localImagePath;
  final DateTime createdAt;

  Bookmark({
    required this.id,
    required this.collectionId,
    required this.type,
    required this.title,
    this.url,
    this.notes,
    this.imageUrl,
    this.faviconUrl,
    this.localImagePath,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'collectionId': collectionId,
        'type': type.name,
        'title': title,
        'url': url,
        'notes': notes,
        'imageUrl': imageUrl,
        'faviconUrl': faviconUrl,
        'localImagePath': localImagePath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
        id: json['id'] as String,
        collectionId: json['collectionId'] as String,
        type: BookmarkType.values.byName(json['type'] as String),
        title: json['title'] as String? ?? '',
        url: json['url'] as String?,
        notes: json['notes'] as String?,
        imageUrl: json['imageUrl'] as String?,
        faviconUrl: json['faviconUrl'] as String?,
        localImagePath: json['localImagePath'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Bookmark copyWith({
    String? id,
    String? collectionId,
    BookmarkType? type,
    String? title,
    String? url,
    String? notes,
    String? imageUrl,
    String? faviconUrl,
    String? localImagePath,
    DateTime? createdAt,
  }) =>
      Bookmark(
        id: id ?? this.id,
        collectionId: collectionId ?? this.collectionId,
        type: type ?? this.type,
        title: title ?? this.title,
        url: url ?? this.url,
        notes: notes ?? this.notes,
        imageUrl: imageUrl ?? this.imageUrl,
        faviconUrl: faviconUrl ?? this.faviconUrl,
        localImagePath: localImagePath ?? this.localImagePath,
        createdAt: createdAt ?? this.createdAt,
      );
}
