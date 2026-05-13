import 'dart:io';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  // Singleton паттерн, чтобы не плодить экземпляры движка TTS
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    // Базовые настройки. Язык выставляем перед каждым воспроизведением.
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setVolume(1.0);

    // Специфические настройки для iOS, чтобы звук работал корректно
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

  Future<void> speak(String text, {required String languageCode}) async {
    if (text.isEmpty) return;

    await init();

    // Проверяем, не говорит ли он уже, чтобы не накладывать звуки
    await _flutterTts.stop();
    await _flutterTts.setLanguage(languageCode);
    await _flutterTts.speak(text);
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> setSlowMode(bool slow) async {
    await init();
    await _flutterTts.setSpeechRate(slow ? 0.3 : 0.45);
  }
}