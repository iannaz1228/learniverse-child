/// A single piece of playable content (lesson, story, quiz),
/// mirroring the `content` collection in Firestore.
class ContentItem {
  const ContentItem({
    required this.id,
    required this.type,
    required this.title,
    required this.difficulty,
    required this.order,
    required this.data,
    this.media = const {},
    this.ageMin = 3,
    this.ageMax = 8,
    this.premium = false,
    this.version = 1,
  });

  final String id;
  final String type;
  final String title;
  final int difficulty;
  final int order;
  final int ageMin;
  final int ageMax;
  final bool premium;
  final int version;
  final Map<String, dynamic> media;
  final Map<String, dynamic> data;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'title': title,
        'difficulty': difficulty,
        'order': order,
        'ageMin': ageMin,
        'ageMax': ageMax,
        'premium': premium,
        'version': version,
        'media': media,
        'data': data,
      };

  factory ContentItem.fromMap(Map map) => ContentItem(
        id: map['id'] as String,
        type: map['type'] as String,
        title: (map['title'] as String?) ?? '',
        difficulty: (map['difficulty'] as int?) ?? 1,
        order: (map['order'] as int?) ?? 0,
        ageMin: (map['ageMin'] as int?) ?? 3,
        ageMax: (map['ageMax'] as int?) ?? 8,
        premium: (map['premium'] as bool?) ?? false,
        version: (map['version'] as int?) ?? 1,
        media: Map<String, dynamic>.from((map['media'] as Map?) ?? {}),
        data: Map<String, dynamic>.from((map['data'] as Map?) ?? {}),
      );
}
