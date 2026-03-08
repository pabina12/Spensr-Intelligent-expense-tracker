import 'package:objectbox/objectbox.dart';

@Entity()
class Category {
  @Id()
  int id;

  /// The name of the category (e.g., "Food", "Transport")
  String? title;

  /// The emoji representing the category
  String? emoji;

  /// Used for backend synchronization tracking
  @Property(type: PropertyType.date)
  DateTime? syncedAt;

  Category({
    this.id = 0,
    required this.title,
    required this.emoji,
    this.syncedAt,
  });

  @override
  String toString() => 'Category(id: $id, title: $title, emoji: $emoji)';
}