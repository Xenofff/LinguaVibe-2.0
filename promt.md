# Project: Linguavibe - Smart Polish Language Reader
**Framework:** Flutter (Dart)
**Target Platform:** iOS (iPhone)
**AI Engine:** Grok API (X.AI)
**State Management:** Provider or Riverpod (on your choice)
**Storage:** Isar or Hive (Local NoSQL)

---

## 1. Core Concept
An application for learning Polish through reading. The user pastes text, interacts with unknown words to get context-aware translations via Grok API, and saves them to a built-in SRS (Spaced Repetition System) flashcard module.

---

## 2. Technical Requirements
- **API Integration:** Connect to Grok API using the user's personal API key.
- **Contextual Translation:** When a user taps a word, send the *entire sentence* to the API to get the correct translation based on context.
- **Local Database:** Store words, translations, examples, and learning progress (SRS metadata) locally.
- **TTS:** Use Flutter's native Text-to-Speech for Polish pronunciation.

---

## 3. UI/UX Architecture

### Home Screen (Main Menu)
- **Header:** App Name "Linguavibe".
- **Grid/List Menu (4 Buttons):**
    1. **"Czytaj" (Read):** Input area for text and reader mode.
    2. **"Słownik" (Dictionary):** List of all saved words with search.
    3. **"Ucz się" (Flashcards):** SRS-based learning session.
    4. **"Ustawienia" (Settings):** App configuration.

### Reading Module ("Czytaj")
- **Input View:** A text field to paste Polish text.
- **Reader View:** Render the text so every word is "clickable".
- **Action on Tap:** Show a bottom sheet with:
    - Original word (lemma form).
    - Translation (via Grok API).
    - Transcription/Audio button.
    - Button: "Dodaj do słownika" (Save to dictionary).

### Flashcards Module ("Ucz się")
- Simple card flip animation.
- Side A: Polish word + Sentence context.
- Side B: Translation + Grammatical note.
- "Easy/Hard" buttons to update SRS intervals.

### Settings ("Ustawienia")
- **Grok API Key:** Secure text field.
- **Theme Toggle:** Options (Light, Dark, System).
- **Language Level:** (A1, A2, B1, etc.) to pass to Grok for simpler explanations.

---

## 4. API Prompt Logic (for Grok)
The app should send the following prompt to the API:
"Translate the word '{word}' from the sentence: '{sentence}'. 
Return a JSON object: 
{
  'lemma': 'base form of word',
  'translation': 'Russian translation',
  'grammar': 'short note (gender, case)',
  'example': 'another simple Polish sentence with this word'
}"

---

## 5. Development Steps
1. Setup Flutter project and dependencies (`http`, `isar`, `flutter_tts`, `provider`).
2. Implement Settings screen and API Key storage (Secure Storage).
3. Create the Local Database schema for `WordModel`.
4. Build the "Reader View" with word-splitting logic.
5. Implement the Flashcard logic (Leitner System).
6. Polish UI with a clean, modern "Vibe" (rounded corners, soft shadows).