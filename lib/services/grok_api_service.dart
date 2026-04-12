import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:linguavibe/models/grok_translation_response.dart';

class GrokApiService {
  // ВНИМАНИЕ: Убедись, что здесь именно api.groq.com
  final String _groqBaseUrl = 'https://api.groq.com/openai/v1';
  String? _apiKey;

  void setApiKey(String key) {
    _apiKey = key.trim();
  }

  bool get hasApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  static const _systemJsonTranslator = '''
You are a Polish–Russian dictionary assistant. Output raw JSON only, no markdown.

Rules for the "translation" field (Russian):
- It MUST be in dictionary/lemma form matching the Polish "lemma": infinitive for verbs, nominative singular for nouns and adjectives (and pronouns where applicable). Do NOT leave the Russian word in the same inflected form as in the sentence context.
- The Polish "lemma" field must be the correct Polish dictionary form (infinitive / nominative singular as appropriate).

All other fields follow the user instructions.''';

  Future<GrokTranslationResponse> translateWord({
    required String word,
    required String sentence,
    String level = 'A1',
  }) async {
    if (!hasApiKey) throw Exception('API key not set.');

    try {
      // Используем модель из твоего списка, которая точно там была
      const String modelId = 'llama-3.3-70b-versatile';

      final prompt = '''Translate the Polish word '$word' from context: '$sentence'.
Return ONLY a JSON object:
{
  "lemma": "base form",
  "translation": "Russian translation",
  "grammar": "gender/case",
  "example": "simple Polish sentence"
}
Level: $level. The Russian "translation" MUST be lemma form (infinitive for verbs, nominative singular for nouns/adjectives), aligned with the Polish lemma. Raw JSON only!''';

      final response = await http.post(
        Uri.parse('$_groqBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': modelId,
          'messages': [
            {'role': 'system', 'content': _systemJsonTranslator},
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        String content = data['choices'][0]['message']['content'].toString().trim();

        // Очистка от markdown ```json ... ```
        if (content.contains('{')) {
          int startIndex = content.indexOf('{');
          int endIndex = content.lastIndexOf('}') + 1;
          content = content.substring(startIndex, endIndex);
        }

        return GrokTranslationResponse.fromJson(jsonDecode(content));
      } else {
        print('ОШИБКА GROQ: ${response.body}');
        throw Exception('Status: ${response.statusCode}');
      }
    } catch (e) {
      print('ОШИБКА В СЕРВИСЕ: $e');
      throw Exception('Translation failed: $e');
    }
  }

  /// Russian dictionary form (infinitive / nominative singular) for a Polish headword.
  Future<String> translatePolishHeadwordToRussian({
    required String polishWord,
    String level = 'A1',
  }) async {
    if (!hasApiKey) throw Exception('API key not set.');

    try {
      const String modelId = 'llama-3.3-70b-versatile';

      final prompt = '''Polish word or phrase: "$polishWord"
Learner level: $level.

Return ONLY a JSON object:
{"translation": "Russian equivalent in dictionary form"}

Russian must be lemma form: infinitive for verbs, nominative singular for nouns and adjectives. One short phrase if the Polish input is a fixed expression. Raw JSON only!''';

      final response = await http.post(
        Uri.parse('$_groqBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': modelId,
          'messages': [
            {'role': 'system', 'content': _systemJsonTranslator},
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        String content =
            data['choices'][0]['message']['content'].toString().trim();

        if (content.contains('{')) {
          final startIndex = content.indexOf('{');
          final endIndex = content.lastIndexOf('}') + 1;
          content = content.substring(startIndex, endIndex);
        }

        final map = jsonDecode(content) as Map<String, dynamic>;
        return (map['translation'] ?? '').toString().trim();
      } else {
        throw Exception('Status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Translation failed: $e');
    }
  }
}