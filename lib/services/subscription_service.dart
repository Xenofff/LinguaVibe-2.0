import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:linguavibe/config/server_config.dart';
import 'package:linguavibe/services/storage_service.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';
import 'package:uuid/uuid.dart';

/// Daily usage limits for free tier; disabled when [isPremium] or custom Groq API key is set.
class SubscriptionService {
  SubscriptionService(this._storage);

  final StorageService _storage;
  static const _uuid = Uuid();

  static const int maxFreeTranslationsPerDay = 10;
  static const int maxFreeParsingsPerDay = 3;

  Future<bool> get isPremium => _storage.getIsPremium();

  Future<void> setPremium(bool value) async {
    await _storage.setIsPremium(value);
    if (!value) {
      await _storage.setSubscriptionExpiresAt(null);
    }
  }

  /// Дата окончания подписки из локального хранилища (обновляется с сервера).
  Future<DateTime?> getSubscriptionExpiryDate() =>
      _storage.getSubscriptionExpiresAt();

  /// Custom Groq key removes limits (same as premium for quotas).
  bool hasCustomApiKey(String apiKeyTrimmed) => apiKeyTrimmed.isNotEmpty;

  Future<bool> isUnlimited(String apiKeyTrimmed) async {
    if (hasCustomApiKey(apiKeyTrimmed)) return true;
    return await _storage.getIsPremium();
  }

  /// Generates UUID once on first launch and persists it.
  Future<String> getOrCreateUserId() async {
    final existing = await _storage.getUserId();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final id = _uuid.v4();
    await _storage.saveUserId(id);
    return id;
  }

  /// Syncs premium status from linguaserver after YooKassa payment.
  Future<void> checkPremiumFromServer(String userId) async {
    try {
      final uri = Uri.parse('${ServerConfig.baseUrl}/api/subscription/$userId');
      http.Response? response;
      try {
        response = await http
            .get(
              uri,
              headers: {'X-App-Key': ServerConfig.appSecretKey},
            )
            .timeout(const Duration(seconds: 3));
      } on TimeoutException {
        return;
      }

      if (response.statusCode != 200) return;

      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final isPremium = data['isPremium'] == true;
      await _storage.setIsPremium(isPremium);

      final expiresRaw = data['expiresAt'];
      if (expiresRaw != null && expiresRaw.toString().isNotEmpty) {
        final parsed = DateTime.tryParse(expiresRaw.toString());
        if (parsed != null) {
          await _storage.setSubscriptionExpiresAt(parsed);
        }
      } else if (!isPremium) {
        await _storage.setSubscriptionExpiresAt(null);
      }
    } catch (_) {
      // Keep local premium flag if server is unreachable.
    }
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
