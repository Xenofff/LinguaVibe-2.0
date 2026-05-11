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
  /// Once true, stays true (user passed 90% or content fits without scroll).
  bool _scrollProgressComplete = false;
  late ReadingText _readingText;

  static const double _noScrollEpsilon = 8.0;

  @override
  void initState() {
    super.initState();
    _readingText = widget.readingText;
    _initDb();
    _scrollController = ScrollController();
    _scrollController.addListener(_scrollListener);
    WidgetsBinding.instance.addPostFrameCallback((_) => _evaluateScrollProgress());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  bool get _shouldOfferMarkRead => _scrollProgressComplete && !_readingText.isRead;

  void _scrollListener() {
    _evaluateScrollProgress();
  }

  void _evaluateScrollProgress() {
    if (_scrollProgressComplete) return;
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    final maxExtent = position.maxScrollExtent;

    if (maxExtent <= _noScrollEpsilon) {
      setState(() => _scrollProgressComplete = true);
      return;
    }

    // Небольшой «хвост» прокрутки: достаточно лёгкого движения
    const shortScrollCap = 160.0;
    if (maxExtent < shortScrollCap && position.pixels > 6) {
      setState(() => _scrollProgressComplete = true);
      return;
    }

    final threshold = maxExtent * 0.9;
    if (position.pixels >= threshold) {
      setState(() => _scrollProgressComplete = true);
    }
  }

  Future<void> _markAsRead() async {
    if (_db == null) return;
    final app = context.read<AppProvider>();
    final updated = _readingText.copyWith(isRead: true);
    await _db!.saveReadingText(updated);
    await app.recordStudyActivity();
    if (!mounted) return;
    setState(() {
      _readingText = updated;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Oznaczono jako przeczytane'),
        backgroundColor: Color(0xFF43E97B),
      ),
    );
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
      builder: (sheetContext) {
        return _WordDetailSheet(
          word: word,
          sentence: sentence,
          translation: translation,
          onSave: () async {
            if (_db == null) return;

            final sheetNavigator = Navigator.of(sheetContext);
            final messenger = ScaffoldMessenger.of(context);
            final app = context.read<AppProvider>();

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

            sheetNavigator.pop();
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Dodano do słownika!'),
                backgroundColor: Color(0xFF43E97B),
              ),
            );
            await app.recordStudyActivity();
          },
          onSpeak: () => _tts.speak(word),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sentences = _splitIntoSentences(_readingText.content);

    return PopScope(
      canPop: !_shouldOfferMarkRead,
      onPopInvokedWithResult: (didPop, result) async {
        if (_shouldOfferMarkRead && !didPop) {
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Oznaczyć jako przeczytane?'),
              content: const Text(
                'Przeczytałeś ten tekst. Czy chcesz oznaczyć go jako przeczytany?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Nie'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final app = context.read<AppProvider>();
                    Navigator.of(dialogContext).pop(true);
                    if (_db != null && mounted) {
                      final updatedText = _readingText.copyWith(isRead: true);
                      await _db!.saveReadingText(updatedText);
                    }
                    await app.recordStudyActivity();
                    if (!mounted) return;
                    setState(() {
                      _readingText = _readingText.copyWith(isRead: true);
                    });
                    navigator.pop();
                  },
                  child: const Text('Tak'),
                ),
              ],
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(_readingText.title),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification ||
                    notification is ScrollEndNotification) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _evaluateScrollProgress());
                }
                return false;
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  _shouldOfferMarkRead ? 100 : 16,
                ),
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
            ),
            if (_shouldOfferMarkRead)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  elevation: 8,
                  color: Colors.white,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                      child: FilledButton.icon(
                        onPressed: _markAsRead,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Oznacz jako przeczytane'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF43E97B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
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
    final isProper = translation.properNoun;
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
          if (isProper) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Имя собственное',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.orange,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _InfoRow(label: 'Translation', value: translation.translation),
          const SizedBox(height: 12),
          _InfoRow(label: 'Grammar', value: translation.grammar),
          const SizedBox(height: 12),
          _InfoRow(label: 'Example', value: translation.example),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isProper ? null : onSave,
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
