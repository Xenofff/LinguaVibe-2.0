import 'package:linguavibe/services/storage_service.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';

/// Daily usage limits for free tier; disabled when [isPremium] or custom Groq API key is set.
class SubscriptionService {
  SubscriptionService(this._storage);

  final StorageService _storage;

  static const int maxFreeTranslationsPerDay = 10;
  static const int maxFreeParsingsPerDay = 3;

  Future<bool> get isPremium => _storage.getIsPremium();

  Future<void> setPremium(bool value) => _storage.setIsPremium(value);

  /// Custom Groq key removes limits (same as premium for quotas).
  bool hasCustomApiKey(String apiKeyTrimmed) => apiKeyTrimmed.isNotEmpty;

  Future<bool> isUnlimited(String apiKeyTrimmed) async {
    if (hasCustomApiKey(apiKeyTrimmed)) return true;
    return await _storage.getIsPremium();
  }

  Future<void> _ensureUsageDayRollover() async {
    await _storage.ensureSubscriptionUsageDayRollover();
  }

  Future<int> get translationsToday async {
    await _ensureUsageDayRollover();
    return await _storage.getTranslationsToday();
  }

  Future<int> get parsingsToday async {
    await _ensureUsageDayRollover();
    return await _storage.getParsingsToday();
  }

  /// Throws [SubscriptionTranslationLimitException] if the user cannot translate.
  Future<void> assertCanTranslateWord(String apiKeyTrimmed) async {
    if (await isUnlimited(apiKeyTrimmed)) return;
    await _ensureUsageDayRollover();
    final n = await _storage.getTranslationsToday();
    if (n >= maxFreeTranslationsPerDay) {
      throw const SubscriptionTranslationLimitException();
    }
  }

  Future<void> recordSuccessfulWordTranslation(String apiKeyTrimmed) async {
    if (await isUnlimited(apiKeyTrimmed)) return;
    await _ensureUsageDayRollover();
    final n = await _storage.getTranslationsToday();
    await _storage.setTranslationsToday(n + 1);
  }

  /// Throws [SubscriptionParsingLimitException] if the user cannot parse a URL.
  Future<void> assertCanParseUrl(String apiKeyTrimmed) async {
    if (await isUnlimited(apiKeyTrimmed)) return;
    await _ensureUsageDayRollover();
    final n = await _storage.getParsingsToday();
    if (n >= maxFreeParsingsPerDay) {
      throw const SubscriptionParsingLimitException();
    }
  }

  Future<void> recordSuccessfulUrlParse(String apiKeyTrimmed) async {
    if (await isUnlimited(apiKeyTrimmed)) return;
    await _ensureUsageDayRollover();
    final n = await _storage.getParsingsToday();
    await _storage.setParsingsToday(n + 1);
  }
}
