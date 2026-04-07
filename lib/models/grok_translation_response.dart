class GrokTranslationResponse {
  final String lemma;
  final String translation;
  final String grammar;
  final String example;

  GrokTranslationResponse({
    required this.lemma,
    required this.translation,
    required this.grammar,
    required this.example,
  });

  factory GrokTranslationResponse.fromJson(Map<String, dynamic> json) {
    // Используем .toString(), чтобы гарантировать стабильность,
    // если API пришлет неожиданные типы данных
    return GrokTranslationResponse(
      lemma: (json['lemma'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
      grammar: (json['grammar'] ?? '').toString(),
      example: (json['example'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lemma': lemma,
      'translation': translation,
      'grammar': grammar,
      'example': example,
    };
  }
}