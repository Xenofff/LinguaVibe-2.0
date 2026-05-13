enum LearningLanguage {
  polish,
  spanish,
  german,
  french,
  english,
}

extension LearningLanguageX on LearningLanguage {
  String get code {
    switch (this) {
      case LearningLanguage.polish:
        return 'pl';
      case LearningLanguage.spanish:
        return 'es';
      case LearningLanguage.german:
        return 'de';
      case LearningLanguage.french:
        return 'fr';
      case LearningLanguage.english:
        return 'en';
    }
  }

  /// Square flag-style emoji (as requested).
  String get flag {
    switch (this) {
      case LearningLanguage.polish:
        return '🇵🇱';
      case LearningLanguage.spanish:
        return '🇪🇸';
      case LearningLanguage.german:
        return '🇩🇪';
      case LearningLanguage.french:
        return '🇫🇷';
      case LearningLanguage.english:
        return '🇬🇧';
    }
  }

  /// Название языка для промптов к LLM (на английском).
  String get groqEnglishName {
    switch (this) {
      case LearningLanguage.polish:
        return 'Polish';
      case LearningLanguage.spanish:
        return 'Spanish';
      case LearningLanguage.german:
        return 'German';
      case LearningLanguage.french:
        return 'French';
      case LearningLanguage.english:
        return 'English';
    }
  }

  /// Locale код для TTS.
  String get ttsLocale {
    switch (this) {
      case LearningLanguage.polish:
        return 'pl-PL';
      case LearningLanguage.spanish:
        return 'es-ES';
      case LearningLanguage.german:
        return 'de-DE';
      case LearningLanguage.french:
        return 'fr-FR';
      case LearningLanguage.english:
        return 'en-US';
    }
  }

  String get nameRu {
    switch (this) {
      case LearningLanguage.polish:
        return 'Польский';
      case LearningLanguage.spanish:
        return 'Испанский';
      case LearningLanguage.german:
        return 'Немецкий';
      case LearningLanguage.french:
        return 'Французский';
      case LearningLanguage.english:
        return 'Английский';
    }
  }

  /// Home tile labels: big = learning language, small = Russian UI.
  String get homeReadTitle {
    switch (this) {
      case LearningLanguage.polish:
        return 'Czytaj';
      case LearningLanguage.spanish:
        return 'Leer';
      case LearningLanguage.german:
        return 'Lesen';
      case LearningLanguage.french:
        return 'Lire';
      case LearningLanguage.english:
        return 'Read';
    }
  }

  String get homeDictionaryTitle {
    switch (this) {
      case LearningLanguage.polish:
        return 'Słownik';
      case LearningLanguage.spanish:
        return 'Diccionario';
      case LearningLanguage.german:
        return 'Wörterbuch';
      case LearningLanguage.french:
        return 'Dictionnaire';
      case LearningLanguage.english:
        return 'Dictionary';
    }
  }

  String get homeStudyTitle {
    switch (this) {
      case LearningLanguage.polish:
        return 'Ucz się';
      case LearningLanguage.spanish:
        return 'Aprende';
      case LearningLanguage.german:
        return 'Lerne';
      case LearningLanguage.french:
        return 'Apprends';
      case LearningLanguage.english:
        return 'Study';
    }
  }

  String get homeSettingsTitle {
    switch (this) {
      case LearningLanguage.polish:
        return 'Ustawienia';
      case LearningLanguage.spanish:
        return 'Ajustes';
      case LearningLanguage.german:
        return 'Einstellungen';
      case LearningLanguage.french:
        return 'Réglages';
      case LearningLanguage.english:
        return 'Settings';
    }
  }
}

LearningLanguage learningLanguageFromCode(String? code) {
  switch ((code ?? '').toLowerCase().trim()) {
    case 'es':
      return LearningLanguage.spanish;
    case 'de':
      return LearningLanguage.german;
    case 'fr':
      return LearningLanguage.french;
    case 'en':
      return LearningLanguage.english;
    case 'pl':
    default:
      return LearningLanguage.polish;
  }
}

