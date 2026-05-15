/// Thrown when the free daily limit for tap-to-translate (Grok) is reached.
class SubscriptionTranslationLimitException implements Exception {
  const SubscriptionTranslationLimitException();

  static const String snackBarMessage =
      'Достигнут дневной лимит переводов. Перейдите на Премиум или добавьте собственный ключ API.';
}

/// Thrown when the free daily limit for URL text import parsing is reached.
class SubscriptionParsingLimitException implements Exception {
  const SubscriptionParsingLimitException();
}
