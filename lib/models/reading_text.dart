import 'package:isar/isar.dart';

part 'reading_text.g.dart';

@collection
class ReadingText {
  Id id = Isar.autoIncrement;

  String title = '';
  String content = '';
  DateTime createdAt = DateTime.now();

  ReadingText();

  ReadingText.create({
    required this.title,
    required this.content,
  }) {
    createdAt = DateTime.now();
  }
}
