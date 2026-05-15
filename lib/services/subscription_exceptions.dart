/// Thrown when the free daily limit for tap-to-translate (Grok) is reached.
class SubscriptionTranslationLimitException implements Exception {
  const SubscriptionTranslationLimitException();
}

/// Thrown when the free daily limit for URL text import parsing is reached.
class SubscriptionParsingLimitException implements Exception {
  const SubscriptionParsingLimitException();
}
