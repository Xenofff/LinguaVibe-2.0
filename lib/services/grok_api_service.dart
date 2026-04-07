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
Level: $level. Raw JSON only!''';

      final response = await http.post(
        Uri.parse('$_groqBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': modelId,
          'messages': [
            {'role': 'system', 'content': 'You are a translator. Output raw JSON only.'},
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
}