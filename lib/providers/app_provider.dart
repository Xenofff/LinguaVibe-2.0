import 'package:flutter/material.dart';

// Используем абсолютные пути проекта для стабильной работы
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/services/grok_api_service.dart';
import 'package:linguavibe/services/storage_service.dart';
import 'package:linguavibe/services/subscription_service.dart';
import 'package:linguavibe/utils/learning_language.dart';

class AppProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  late final SubscriptionService subscriptionService =
      SubscriptionService(_storageService);
  final GrokApiService _grokApiService = GrokApiService();

  String _apiKey = '';
  String _themeMode = 'system';
  LearningLanguage _learningLanguage = LearningLanguage.polish;
  int _maxWordsPerSession = 20;
  bool _onboardingDone = false;
  int _streakDays = 0;
  String _tileStyle = 'gradient';
  bool _isLoading = false;
  bool _isPremium = false;
  DateTime? _subscriptionExpiresAt;

  String get apiKey => _apiKey;
  String get themeMode => _themeMode;
  LearningLanguage get learningLanguage => _learningLanguage;
  int get maxWordsPerSession => _maxWordsPerSession;
  bool get onboardingDone => _onboardingDone;
  int get streakDays => _streakDays;
  String get tileStyle => _tileStyle;
  bool get isLoading => _isLoading;
  bool get isPremium => _isPremium;
  DateTime? get subscriptionExpiresAt => _subscriptionExpiresAt;
  GrokApiService get grokApiService => _grokApiService;

  // Проверка наличия ключа для UI
  bool get hasApiKey => _apiKey.isNotEmpty;

  Future<void> init() async {
    _apiKey = await _storageService.getApiKey() ?? '';
    _themeMode = await _storageService.getThemeMode();
    _learningLanguage =
        learningLanguageFromCode(await _storageService.getLearningLanguage());
    DatabaseService.setActiveLanguageCode(_learningLanguage.code);
    _maxWordsPerSession = await _storageService.getMaxWordsPerSession();
    _onboardingDone = await _storageService.isOnboardingDone();
    _streakDays = await _storageService.getStreakCount();
    _tileStyle = await _storageService.getTileStyle();
    if (_apiKey.isNotEmpty) {
      _grokApiService.setApiKey(_apiKey);
    }
    _grokApiService.setSubscriptionGuard(subscriptionService, () => _apiKey);

    final userId = await subscriptionService.getOrCreateUserId();
    await subscriptionService.checkPremiumFromServer(userId);
    _isPremium = await _storageService.getIsPremium();
    _subscriptionExpiresAt =
        await subscriptionService.getSubscriptionExpiryDate();

    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key;
    _grokApiService.setApiKey(key);
    await _storageService.saveApiKey(key);
    notifyListeners();
  }

  Future<void> setPremium(bool value) async {
    _isPremium = value;
    await subscriptionService.setPremium(value);
    if (!value) {
      _subscriptionExpiresAt = null;
    }
    notifyListeners();
  }

  Future<void> refreshSubscriptionFromServer() async {
    final userId = await subscriptionService.getOrCreateUserId();
    await subscriptionService.checkPremiumFromServer(userId);
    _isPremium = await _storageService.getIsPremium();
    _subscriptionExpiresAt =
        await subscriptionService.getSubscriptionExpiryDate();
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    _themeMode = mode;
    await _storageService.saveThemeMode(mode);
    notifyListeners();
  }

  Future<void> setLearningLanguage(LearningLanguage language) async {
    _learningLanguage = language;
    await _storageService.saveLearningLanguage(language.code);
    DatabaseService.setActiveLanguageCode(language.code);
    notifyListeners();
  }

  Future<void> setMaxWordsPerSession(int value) async {
    _maxWordsPerSession = value;
    await _storageService.saveMaxWordsPerSession(value);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    await _storageService.setOnboardingDone(true);
    notifyListeners();
  }

  Future<void> recordStudyActivity() async {
    _streakDays = await _storageService.recordStudyActivity();
    notifyListeners();
  }

  Future<void> setTileStyle(String style) async {
    _tileStyle = style;
    await _storageService.saveTileStyle(style);
    notifyListeners();
  }

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}