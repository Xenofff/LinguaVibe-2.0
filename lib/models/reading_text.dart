import 'package:isar/isar.dart';

part 'reading_text.g.dart';

@collection
class ReadingText {
  Id id = Isar.autoIncrement;

  String title = '';
  String content = '';
  DateTime createdAt = DateTime.now();
  bool isRead = false;

  ReadingText();

  ReadingText.create({
    required this.title,
    required this.content,
  }) {
    createdAt = DateTime.now();
  }

  ReadingText copyWith({
    Id? id,
    String? title,
    String? content,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return ReadingText()
      ..id = id ?? this.id
      ..title = title ?? this.title
      ..content = content ?? this.content
      ..createdAt = createdAt ?? this.createdAt
      ..isRead = isRead ?? this.isRead;
  }
}
