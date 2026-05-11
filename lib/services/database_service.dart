import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/word_model.dart';
import '../models/reading_text.dart';

/// Отдельный файл Isar на каждый код языка обучения (`isar_pl`, `isar_es`, …).
/// Активный язык задаётся через [setActiveLanguageCode] до вызова [getInstance].
class DatabaseService {
  DatabaseService._(this._isar);

  static String _activeLanguageCode = 'pl';
  static final Map<String, DatabaseService> _cache = {};

  final Isar _isar;

  static void setActiveLanguageCode(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return;
    _activeLanguageCode = normalized;
  }

  static String get activeLanguageCode => _activeLanguageCode;

  static Future<DatabaseService> getInstance() async {
    final code = _activeLanguageCode;
    final existing = _cache[code];
    if (existing != null) return existing;

    final dir = await getApplicationDocumentsDirectory();
    final name = 'isar_$code';
    final isar = await Isar.open(
      [WordModelSchema, ReadingTextSchema],
      directory: dir.path,
      name: name,
    );
    final svc = DatabaseService._(isar);
    _cache[code] = svc;
    return svc;
  }

  Isar get isar => _isar;

  Future<List<WordModel>> getAllWords({String? searchQuery}) async {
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
