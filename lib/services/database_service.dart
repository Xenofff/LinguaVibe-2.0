import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/word_model.dart';
import '../models/reading_text.dart';

class DatabaseService {
  static DatabaseService? _instance;
  final Isar _isar; // Сделал финальной и привязанной к экземпляру

  // Приватный конструктор теперь принимает готовую базу
  DatabaseService._(this._isar);

  static Future<DatabaseService> getInstance() async {
    if (_instance == null) {
      final dir = await getApplicationDocumentsDirectory();

      // Проверяем, не открыта ли уже база (важно для горячей перезагрузки)
      final isar = Isar.getInstance() ??
          await Isar.open(
            [WordModelSchema, ReadingTextSchema],
            directory: dir.path,
          );

      _instance = DatabaseService._(isar);
    }
    return _instance!;
  }

  Isar get isar => _isar;

  Future<List<WordModel>> getAllWords({String? searchQuery}) async {
    // Используем фильтры Isar напрямую, это быстрее для i9 и памяти
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final lowerQuery = searchQuery.toLowerCase();
      return await _isar.wordModels
          .filter()
          .lemmaContains(lowerQuery, caseSensitive: false)
          .or()
          .translationContains(lowerQuery, caseSensitive: false)
          .or()
          .originalWordContains(lowerQuery, caseSensitive: false)
          .sortByCreatedAtDesc()
          .findAll();
    }

    return await _isar.wordModels.where().sortByCreatedAtDesc().findAll();
  }

  Future<List<WordModel>> getWordsDueForReview() async {
    final now = DateTime.now();
    return await _isar.wordModels
        .filter()
        .nextReviewLessThan(now)
        .isMasteredEqualTo(false)
        .findAll();
  }

  Future<WordModel?> getWordByLemma(String lemma) async {
    return await _isar.wordModels
        .filter()
        .lemmaEqualTo(lemma, caseSensitive: false)
        .findFirst();
  }

  Future<void> saveWord(WordModel word) async {
    await _isar.writeTxn(() async {
      final existing = await getWordByLemma(word.lemma);
      if (existing != null) {
        word.id = existing.id;
      }
      await _isar.wordModels.put(word);
    });
  }

  Future<void> deleteWord(int id) async {
    await _isar.writeTxn(() async {
      await _isar.wordModels.delete(id);
    });
  }

  Future<int> getTotalWords() async {
    return await _isar.wordModels.count();
  }

  Future<int> getWordsDueCount() async {
    final now = DateTime.now();
    return await _isar.wordModels
        .filter()
        .nextReviewLessThan(now)
        .isMasteredEqualTo(false)
        .count();
  }

  Future<void> saveReadingText(ReadingText readingText) async {
    await _isar.writeTxn(() async {
      await _isar.readingTexts.put(readingText);
    });
  }
}
