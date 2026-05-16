import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _secureStorage = FlutterSecureStorage();
  static const _apiKeyKey = 'grok_api_key';
  static const _themeKey = 'theme_mode';
  static const _learningLanguageKey = 'learning_language';
  static const _maxWordsPerSessionKey = 'max_words_per_session';
  static const _onboardingDoneKey = 'onboarding_done';
  static const _streakCountKey = 'streak_count';
  static const _lastActivityDayKey = 'last_activity_day'; // yyyy-mm-dd
  static const _tileStyleKey = 'tile_style'; // gradient | monochrome
  static const _isPremiumKey = 'subscription_is_premium';
  static const _subscriptionExpiresAtKey = 'subscription_expires_at';
  static const _usageDayKey = 'subscription_usage_day'; // yyyy-mm-dd
  static const _translationsTodayKey = 'subscription_translations_today';
  static const _parsingsTodayKey = 'subscription_parsings_today';
  static const _userIdKey = 'app_user_id';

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

  Future<bool> getIsPremium() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isPremiumKey) ?? false;
  }

  Future<void> setIsPremium(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isPremiumKey, value);
  }

  Future<DateTime?> getSubscriptionExpiresAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_subscriptionExpiresAtKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setSubscriptionExpiresAt(DateTime? expiresAt) async {
    final prefs = await SharedPreferences.getInstance();
    if (expiresAt == null) {
      await prefs.remove(_subscriptionExpiresAtKey);
      return;
    }
    await prefs.setString(
      _subscriptionExpiresAtKey,
      expiresAt.toUtc().toIso8601String(),
    );
  }

  /// Resets daily counters when the calendar day changes (local midnight rollover).
  Future<void> ensureSubscriptionUsageDayRollover() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dayKey(DateTime.now());
    final stored = prefs.getString(_usageDayKey);
    if (stored != today) {
      await prefs.setString(_usageDayKey, today);
      await prefs.setInt(_translationsTodayKey, 0);
      await prefs.setInt(_parsingsTodayKey, 0);
    }
  }

  Future<int> getTranslationsToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_translationsTodayKey) ?? 0;
  }

  Future<void> setTranslationsToday(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_translationsTodayKey, value);
  }

  Future<int> getParsingsToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_parsingsTodayKey) ?? 0;
  }

  Future<void> setParsingsToday(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_parsingsTodayKey, value);
  }

  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> saveUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
  }
}
