import 'dart:io';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setVolume(1.0);

    if (Platform.isIOS) {
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
      );
    }

    _isInitialized = true;
  }

  bool _isAvailableResult(dynamic result) {
    if (result == true) return true;
    if (result == 1) return true;
    if (result is String && result.toLowerCase() == 'true') return true;
    return false;
  }

  /// Проверка доступности языка в системном TTS (вызывать при нажатии на озвучку).
  Future<bool> isLanguageReady(String languageCode) async {
    await init();

    if (Platform.isAndroid) {
      try {
        final engines = await _flutterTts.getEngines;
        if (engines is List && engines.isEmpty) {
          return false;
        }
      } catch (_) {
        return false;
      }
    }

    var available = await _flutterTts.isLanguageAvailable(languageCode);
    if (_isAvailableResult(available)) return true;

    final base = languageCode.split('-').first;
    if (base != languageCode) {
      available = await _flutterTts.isLanguageAvailable(base);
      if (_isAvailableResult(available)) return true;
    }

    return false;
  }

  /// Возвращает `true`, если озвучка запущена; `false` — язык/движок недоступны.
  Future<bool> speak(String text, {required String languageCode}) async {
    if (text.isEmpty) return false;

    await init();

    if (!await isLanguageReady(languageCode)) {
      return false;
    }

    try {
      await _flutterTts.stop();
      await _flutterTts.setLanguage(languageCode);
      final result = await _flutterTts.speak(text);
      if (result == 0) return false;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> setSlowMode(bool slow) async {
    await init();
    await _flutterTts.setSpeechRate(slow ? 0.3 : 0.45);
  }
}
