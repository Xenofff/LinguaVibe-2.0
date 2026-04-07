import 'package:isar/isar.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/models/reading_text.dart';

class TextRepository {
  static final TextRepository _instance = TextRepository._internal();
  factory TextRepository() => _instance;
  TextRepository._internal();

  Future<List<ReadingText>> getAllTexts() async {
    final db = await DatabaseService.getInstance();
    return await db.isar.readingTexts.where().sortByCreatedAtDesc().findAll();
  }

  Future<ReadingText?> getTextById(int id) async {
    final db = await DatabaseService.getInstance();
    return await db.isar.readingTexts.get(id);
  }

  Future<void> saveText(ReadingText text) async {
    final db = await DatabaseService.getInstance();
    await db.isar.writeTxn(() async {
      await db.isar.readingTexts.put(text);
    });
  }

  Future<void> deleteText(int id) async {
    final db = await DatabaseService.getInstance();
    await db.isar.writeTxn(() async {
      await db.isar.readingTexts.delete(id);
    });
  }

  Future<int> getTotalTexts() async {
    final db = await DatabaseService.getInstance();
    return await db.isar.readingTexts.count();
  }
}
