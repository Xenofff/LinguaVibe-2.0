import 'package:flutter/material.dart';

// Используем абсолютные пути проекта для стабильной работы
import 'package:linguavibe/services/grok_api_service.dart';
import 'package:linguavibe/services/storage_service.dart';

class AppProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  final GrokApiService _grokApiService = GrokApiService();

  String _apiKey = '';
  String _themeMode = 'system';
  String _languageLevel = 'A1';
  bool _isLoading = false;

  String get apiKey => _apiKey;
  String get themeMode => _themeMode;
  String get languageLevel => _languageLevel;
  bool get isLoading => _isLoading;
  GrokApiService get grokApiService => _grokApiService;

  // Проверка наличия ключа для UI
  bool get hasApiKey => _apiKey.isNotEmpty;

  Future<void> init() async {
    _apiKey = await _storageService.getApiKey() ?? '';
    _themeMode = await _storageService.getThemeMode();
    _languageLevel = await _storageService.getLanguageLevel();

    if (_apiKey.isNotEmpty) {
      _grokApiService.setApiKey(_apiKey);
    }

    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key;
    _grokApiService.setApiKey(key);
    await _storageService.saveApiKey(key);
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    _themeMode = mode;
    await _storageService.saveThemeMode(mode);
    notifyListeners();
  }

  Future<void> setLanguageLevel(String level) async {
    _languageLevel = level;
    await _storageService.saveLanguageLevel(level);
    notifyListeners();
  }

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}