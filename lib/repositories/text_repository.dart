import 'package:isar/isar.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/models/reading_text.dart';
import 'package:linguavibe/services/web_parser_service.dart';
import 'package:linguavibe/services/subscription_service.dart';

class TextRepository {
  static final TextRepository _instance = TextRepository._internal();
  factory TextRepository() => _instance;
  TextRepository._internal();

  final _webParserService = WebParserService();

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

  /// Parse a URL and return extracted title and content
  Future<Map<String, String>?> parseUrl(
    String url, {
    SubscriptionService? subscriptionService,
    String apiKeyForLimits = '',
  }) async {
    return await _webParserService.parseUrl(
      url,
      subscriptionService: subscriptionService,
      apiKeyForLimits: apiKeyForLimits,
    );
  }
}
