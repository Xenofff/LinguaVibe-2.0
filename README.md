# Linguavibe - Smart Polish Language Reader

An application for learning Polish through reading. The user pastes text, interacts with unknown words to get context-aware translations via Grok API, and saves them to a built-in SRS (Spaced Repetition System) flashcard module.

## Setup

1. Clone and open in your IDE
2. Run `flutter pub get` to install dependencies
3. Run `dart run build_runner build` to generate Isar code
4. Open `ios/Runner.xcworkspace` in Xcode
5. Run on your iPhone

## Features

- **Czytaj (Read)** - Paste Polish text, tap any word for AI-powered contextual translation
- **Słownik (Dictionary)** - Browse all saved words with search functionality
- **Ucz się (Flashcards)** - SRS-based flashcard review with Leitner system
- **Ustawienia (Settings)** - Configure Grok API key, theme, and language level

## Tech Stack

- Flutter (Dart)
- Grok API (X.AI) for translations
- Isar for local database
- Provider for state management
- flutter_tts for Polish pronunciation
