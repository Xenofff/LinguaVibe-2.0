import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _secureStorage = FlutterSecureStorage();
  static const _apiKeyKey = 'grok_api_key';
  static const _themeKey = 'theme_mode';
  static const _levelKey = 'language_level';
  static const _learningLanguageKey = 'learning_language';
  static const _maxWordsPerSessionKey = 'max_words_per_session';
  static const _onboardingDoneKey = 'onboarding_done';
  static const _streakCountKey = 'streak_count';
  static const _lastActivityDayKey = 'last_activity_day'; // yyyy-mm-dd
  static const _tileStyleKey = 'tile_style'; // gradient | monochrome

  Future<void> saveApiKey(String key) async {
    await _secureStorage.write(key: _apiKeyKey, value: key);
  }

  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: _apiKeyKey);
  }

  Future<void> deleteApiKey() async {
    await _secureStorage.delete(key: _apiKeyKey);
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
  }

  Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'system';
  }

  Future<void> saveLanguageLevel(String level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_levelKey, level);
  }

  Future<String> getLanguageLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_levelKey) ?? 'A1';
  }

  Future<void> saveLearningLanguage(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_learningLanguageKey, code);
  }

  Future<String> getLearningLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_learningLanguageKey) ?? 'pl';
  }

  Future<void> saveMaxWordsPerSession(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_maxWordsPerSessionKey, value);
  }

  Future<int> getMaxWordsPerSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_maxWordsPerSessionKey) ?? 20;
  }

  Future<void> setOnboardingDone(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingDoneKey, value);
  }

  Future<bool> isOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingDoneKey) ?? false;
  }

  Future<int> getStreakCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_streakCountKey) ?? 0;
  }

  /// Records a learning activity (word added OR text read).
  /// Updates streak based on local device date.
  Future<int> recordStudyActivity() async {
    final prefs = await SharedPreferences.getInstance();

    final now = DateTime.now();
    final today = _dayKey(now);
    final last = prefs.getString(_lastActivityDayKey);
    final current = prefs.getInt(_streakCountKey) ?? 0;

    if (last == today) {
      return current;
    }

    final yesterday = _dayKey(now.subtract(const Duration(days: 1)));
    final next = (last == yesterday) ? (current + 1) : 1;

    await prefs.setString(_lastActivityDayKey, today);
    await prefs.setInt(_streakCountKey, next);
    return next;
  }

  String _dayKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> saveTileStyle(String style) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tileStyleKey, style);
  }

  Future<String> getTileStyle() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tileStyleKey) ?? 'gradient';
  }
}
