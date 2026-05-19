import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:linguavibe/config/server_config.dart';
import 'package:linguavibe/models/grok_translation_response.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';
import 'package:linguavibe/services/subscription_service.dart';
import 'package:linguavibe/utils/learning_language.dart';

class GrokApiService {
  static const String _groqDirectUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  String? _apiKey;
  SubscriptionService? _subscription;
  String Function()? _apiKeyForLimits;

  void setApiKey(String key) {
    _apiKey = key.trim();
  }

  void setSubscriptionGuard(
    SubscriptionService? service,
    String Function() apiKeyForLimits,
  ) {
    _subscription = service;
    _apiKeyForLimits = apiKeyForLimits;
  }

  /// User-provided Groq key in settings — direct API, proxy ignored.
  bool get hasCustomApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  /// Can call Groq (own key or server proxy).
  bool get canUseGroq => hasCustomApiKey || ServerConfig.groqProxyUrl.isNotEmpty;

  /// @deprecated Use [hasCustomApiKey] or [canUseGroq].
  bool get hasApiKey => hasCustomApiKey;

  static const _systemJsonExampleGenerator = '''
You generate short example sentences for language learners. Output raw JSON only, no markdown.

Rules:
- Return a SIMPLE, natural sentence for the given learning language.
- Use the given word/headword in the sentence exactly once (or the closest natural form if needed).
- Keep it short and clear (A1–B1 style).
''';

  String _translationSystemPrompt(LearningLanguage learningLanguage) {
    final L = learningLanguage.groqEnglishName;
    return '''
You are a $L–Russian dictionary assistant. Output raw JSON only, no markdown.

Rules:
- The reading text is in $L. The tapped token is taken from that text.
- "lemma": correct dictionary headword form in $L for the tapped word (infinitive for verbs, nominative singular for nouns/adjectives where applicable for $L).
- "translation": Russian equivalent in dictionary/lemma form (infinitive for verbs, nominative singular for nouns/adjectives), aligned with the $L lemma. Do NOT leave Russian in the same contextual inflection as in the sentence unless it coincides with the lemma form.
- "grammar": brief grammatical note for the tapped word, written entirely in Russian (e.g. женский род, несовершенный вид, 3-е лицо единственного числа). The grammar field must be in Russian language. Translate all grammatical terms to Russian.
- "example": ONE short natural sentence ONLY in $L that illustrates the lemma.
- "properNoun": true if the tapped token is a proper noun (person, place, organization, brand, etc.), otherwise false.
''';
  }

  String _headwordSystemPrompt(LearningLanguage learningLanguage) {
    final L = learningLanguage.groqEnglishName;
    return '''
You are a $L–Russian dictionary assistant. Output raw JSON only, no markdown.

The headword is in $L. Return Russian "translation" in dictionary/lemma form (infinitive for verbs, nominative singular for nouns/adjectives).
''';
  }

  Future<http.Response> _postWithTimeout(
    Uri uri,
    Map<String, String> headers,
    String body,
  ) {
    return http
        .post(uri, headers: headers, body: body)
        .timeout(
          const Duration(seconds: 30),
          onTimeout: () => throw TimeoutException('Groq API request timed out'),
        );
  }

  /// Direct Groq if user key is set; otherwise linguaserver proxy with X-App-Key.
  Future<http.Response> _postChatCompletion(Map<String, dynamic> body) async {
    final encodedBody = jsonEncode(body);

    if (hasCustomApiKey) {
      return _postWithTimeout(
        Uri.parse(_groqDirectUrl),
        {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_apiKey',
        },
        encodedBody,
      );
    }

    return _postWithTimeout(
      Uri.parse(ServerConfig.groqProxyUrl),
      {
        'Content-Type': 'application/json; charset=utf-8',
        'X-App-Key': ServerConfig.appSecretKey,
      },
      encodedBody,
    );
  }

  Future<GrokTranslationResponse> translateWord({
    required String word,
    required String sentence,
    required LearningLanguage learningLanguage,
  }) async {
    if (!canUseGroq) throw Exception('API not available.');

    final keyForLimits = (_apiKeyForLimits?.call() ?? '').trim();
    final subscription = _subscription;
    if (subscription != null) {
      await subscription.assertCanTranslateWord(keyForLimits);
    }

    try {
      const String modelId = 'llama-3.1-8b-instant';
      final L = learningLanguage.groqEnglishName;

      final prompt = '''Tapped word: '$word'
Context sentence ($L): '$sentence'

Return ONLY a JSON object:
{
  "lemma": "headword in $L",
  "translation": "Russian translation (lemma form)",
  "grammar": "brief grammar note in Russian only",
  "example": "one simple sentence only in $L",
  "properNoun": false
}

The grammar field must be in Russian language. Translate all grammatical terms to Russian.
Raw JSON only.''';

      final response = await _postChatCompletion({
        'model': modelId,
        'messages': [
          {
            'role': 'system',
            'content': _translationSystemPrompt(learningLanguage),
          },
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.1,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        String content =
            data['choices'][0]['message']['content'].toString().trim();

        if (content.contains('{')) {
          final startIndex = content.indexOf('{');
          final endIndex = content.lastIndexOf('}') + 1;
          content = content.substring(startIndex, endIndex);
        }

        final parsed = GrokTranslationResponse.fromJson(jsonDecode(content));
        if (subscription != null) {
          await subscription.recordSuccessfulWordTranslation(keyForLimits);
        }
        return parsed;
      } else {
        throw Exception('Status: ${response.statusCode}');
      }
    } catch (e) {
      if (e is SubscriptionTranslationLimitException) rethrow;
      throw Exception('Translation failed: $e');
    }
  }

  Future<String> translateHeadwordToRussian({
    required String headword,
    required LearningLanguage learningLanguage,
  }) async {
    if (!canUseGroq) throw Exception('API not available.');

    try {
      const String modelId = 'llama-3.3-70b-versatile';
      final L = learningLanguage.groqEnglishName;

      final prompt = '''$L word or phrase: "$headword"

Return ONLY a JSON object:
{"translation": "Russian equivalent in dictionary form"}

Russian must be lemma form: infinitive for verbs, nominative singular for nouns and adjectives. Raw JSON only.''';

      final response = await _postChatCompletion({
        'model': modelId,
        'messages': [
          {
            'role': 'system',
            'content': _headwordSystemPrompt(learningLanguage),
          },
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.1,
      });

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

  Future<String> generateExampleSentence({
    required String headword,
    required String learningLanguageName,
  }) async {
    if (!canUseGroq) throw Exception('API not available.');

    try {
      const String modelId = 'llama-3.3-70b-versatile';

      final prompt = '''Learning language: $learningLanguageName
Headword: "$headword"

Return ONLY a JSON object:
{"example": "one example sentence in the learning language"}

Raw JSON only!''';

      final response = await _postChatCompletion({
        'model': modelId,
        'messages': [
          {'role': 'system', 'content': _systemJsonExampleGenerator},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.3,
      });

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
        return (map['example'] ?? '').toString().trim();
      } else {
        throw Exception('Status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Example generation failed: $e');
    }
  }
}
