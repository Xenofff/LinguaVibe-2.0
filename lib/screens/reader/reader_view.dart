import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/models/reading_text.dart';
import 'package:linguavibe/models/grok_translation_response.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/services/tts_service.dart';
import 'package:linguavibe/models/word_model.dart';

class ReaderView extends StatefulWidget {
  final ReadingText readingText;

  const ReaderView({super.key, required this.readingText});

  @override
  State<ReaderView> createState() => _ReaderViewState();
}

class _ReaderViewState extends State<ReaderView> {
  bool _isLoading = false;
  DatabaseService? _db;
  final TtsService _tts = TtsService();
  late final ScrollController _scrollController;
  bool _hasReachedEnd = false;

  @override
  void initState() {
    super.initState();
    _initDb();
    _scrollController = ScrollController();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.atEdge &&
        _scrollController.position.pixels != 0) {
      // User has reached the end
      if (!_hasReachedEnd) {
        setState(() => _hasReachedEnd = true);
      }
    } else {
      // User scrolled away from end
      if (_hasReachedEnd) {
        setState(() => _hasReachedEnd = false);
      }
    }
  }

  Future<void> _initDb() async {
    final dbInstance = await DatabaseService.getInstance();
    if (mounted) {
      setState(() => _db = dbInstance);
    }
  }

  List<String> _splitIntoSentences(String content) {
    final sentences = <String>[];
    final sentenceRegex = RegExp(r'[^.!?]+[.!?]*');
    final matches = sentenceRegex.allMatches(content);
    for (final match in matches) {
      final sentence = match.group(0)!.trim();
      if (sentence.isNotEmpty) {
        sentences.add(sentence);
      }
    }
    if (sentences.isEmpty && content.trim().isNotEmpty) {
      sentences.add(content.trim());
    }
    return sentences;
  }

  List<TextSpan> _buildWordSpans(String sentence, BuildContext context) {
    final spans = <TextSpan>[];
    final wordRegex =
        RegExp(r'([\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ]+)([^\s\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ]*)');
    final matches = wordRegex.allMatches(sentence);
    int lastEnd = 0;

    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: sentence.substring(lastEnd, match.start),
          style: const TextStyle(
            fontSize: 19,
            height: 1.5,
            color: Colors.black,
          ),
        ));
      }

      final word = match.group(1)!;
      final punctuation = match.group(2) ?? '';

      spans.add(
        TextSpan(
          text: word,
          style: const TextStyle(
            fontSize: 19,
            height: 1.5,
            color: Colors.black,
            decoration: TextDecoration.underline,
            decorationColor: Colors.black26,
            decorationThickness: 1,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _onWordTap(word, sentence),
        ),
      );

      if (punctuation.isNotEmpty) {
        spans.add(TextSpan(
          text: punctuation,
          style: const TextStyle(
            fontSize: 19,
            height: 1.5,
            color: Colors.black,
          ),
        ));
      }

      lastEnd = match.end;
    }

    if (lastEnd < sentence.length) {
      spans.add(TextSpan(
        text: sentence.substring(lastEnd),
        style: const TextStyle(
          fontSize: 19,
          height: 1.5,
          color: Colors.black,
        ),
      ));
    }

    return spans;
  }

  Future<void> _onWordTap(String word, String sentence) async {
    final appProvider = context.read<AppProvider>();

    if (!appProvider.grokApiService.hasApiKey) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ustaw klucz API Grok w Ustawieniach.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final translation = await appProvider.grokApiService.translateWord(
        word: word,
        sentence: sentence,
        level: appProvider.languageLevel,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        _showWordBottomSheet(word, sentence, translation);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Błąd: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showWordBottomSheet(
    String word,
    String sentence,
    GrokTranslationResponse translation,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return _WordDetailSheet(
          word: word,
          sentence: sentence,
          translation: translation,
          onSave: () async {
            if (_db == null) return;

            final wordModel = WordModel.create(
              lemma: translation.lemma,
              originalWord: word,
              translation: translation.translation,
              grammar: translation.grammar,
              exampleSentence: translation.example,
              contextSentence: sentence,
            );

            await _db!.saveWord(wordModel);

            if (!mounted) return;

            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Dodano do słownika!'),
                backgroundColor: Color(0xFF43E97B),
              ),
            );
          },
          onSpeak: () => _tts.speak(word),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sentences = _splitIntoSentences(widget.readingText.content);

    return PopScope(
      canPop: !_hasReachedEnd,
      onPopInvoked: (didPop) async {
        if (_hasReachedEnd && !didPop) {
          // User pressed back button and we're at the end
          final shouldMarkAsRead = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Mark as read?'),
              content: const Text(
                  'You have finished reading this text. Would you like to mark it as read?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('No'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop(true);
                    // Mark as read in database
                    if (_db != null && mounted) {
                      final updatedText =
                          widget.readingText.copyWith(isRead: true);
                      await _db!.saveReadingText(updatedText);
                    }
                    if (mounted) {
                      Navigator.of(context).pop(); // Go back to reading list
                    }
                  },
                  child: const Text('Yes'),
                ),
              ],
            ),
          );
          // If user confirmed, the navigation back is handled in the dialog
          // If user cancelled, we stay on the page (PopScope will allow pop since canPop is true when not at end)
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(widget.readingText.title),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sentences.map((sentence) {
                  final spans = _buildWordSpans(sentence, context);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: RichText(
                      text: TextSpan(children: spans),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black26,
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _WordDetailSheet extends StatelessWidget {
  final String word;
  final String sentence;
  final GrokTranslationResponse translation;
  final VoidCallback onSave;
  final VoidCallback onSpeak;

  const _WordDetailSheet({
    required this.word,
    required this.sentence,
    required this.translation,
    required this.onSave,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lemma: ${translation.lemma}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up),
                onPressed: onSpeak,
                iconSize: 28,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 20),
          _InfoRow(label: 'Translation', value: translation.translation),
          const SizedBox(height: 12),
          _InfoRow(label: 'Grammar', value: translation.grammar),
          const SizedBox(height: 12),
          _InfoRow(label: 'Example', value: translation.example),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.add),
              label: const Text('Dodaj do słownika'),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}
