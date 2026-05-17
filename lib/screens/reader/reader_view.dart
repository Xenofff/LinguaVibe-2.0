import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/models/reading_text.dart';
import 'package:linguavibe/models/grok_translation_response.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/services/tts_service.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/utils/learning_language.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';
import 'package:linguavibe/widgets/subscription_dialogs.dart';
import 'package:linguavibe/widgets/tts_setup_dialog.dart';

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
  double _horizontalDragDx = 0;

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

  Future<void> _markReadAndExit() async {
    if (_db == null) return;
    final app = context.read<AppProvider>();
    final updated = _readingText.copyWith(isRead: true);
    await _db!.saveReadingText(updated);
    await app.recordStudyActivity();
    if (!mounted || !context.mounted) return;
    Navigator.of(context).pop();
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
    final theme = Theme.of(context);
    final baseColor = theme.textTheme.bodyLarge?.color ?? theme.colorScheme.onSurface;
    final baseStyle = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 19,
      height: 1.5,
      color: baseColor,
    );
    final underlineColor = theme.colorScheme.onSurface.withValues(alpha: 0.18);
    final underlineDecorationColor = theme.colorScheme.onSurface.withValues(alpha: 0.28);

    final spans = <TextSpan>[];
    final wordRegex =
        RegExp(r'([\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ]+)([^\s\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ]*)');
    final matches = wordRegex.allMatches(sentence);
    int lastEnd = 0;

    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: sentence.substring(lastEnd, match.start),
          style: baseStyle,
        ));
      }

      final word = match.group(1)!;
      final punctuation = match.group(2) ?? '';

      spans.add(
        TextSpan(
          text: word,
          style: baseStyle.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: underlineDecorationColor,
            decorationThickness: 1,
            shadows: [
              Shadow(
                color: underlineColor,
                offset: const Offset(0, 0),
                blurRadius: 0,
              ),
            ],
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _onWordTap(word, sentence),
        ),
      );

      if (punctuation.isNotEmpty) {
        spans.add(TextSpan(
          text: punctuation,
          style: baseStyle,
        ));
      }

      lastEnd = match.end;
    }

    if (lastEnd < sentence.length) {
      spans.add(TextSpan(
        text: sentence.substring(lastEnd),
        style: baseStyle,
      ));
    }

    return spans;
  }

  Future<void> _onWordTap(String word, String sentence) async {
    final appProvider = context.read<AppProvider>();

    if (!appProvider.grokApiService.canUseGroq) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Сервис перевода недоступен. Проверьте подключение или добавьте ключ API Groq в Настройках.'),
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
        learningLanguage: appProvider.learningLanguage,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        _showWordBottomSheet(word, sentence, translation);
      }
    } on SubscriptionTranslationLimitException {
      if (mounted) {
        setState(() => _isLoading = false);
        await showSubscriptionLimitDialog(
          context,
          kind: SubscriptionLimitKind.translation,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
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
                content: Text('Добавлено в словарь'),
                backgroundColor: Color(0xFF43E97B),
              ),
            );
            await app.recordStudyActivity();
          },
          onSpeak: () => speakWithTtsCheck(
            context,
            () => _tts.speak(
              word,
              languageCode:
                  context.read<AppProvider>().learningLanguage.ttsLocale,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentences = _splitIntoSentences(_readingText.content);

    return PopScope(
      canPop: !_shouldOfferMarkRead,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !_shouldOfferMarkRead) return;
        final choice = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Отметить как прочитанное?'),
            content: const Text(
              'Вы дочитали этот текст. Отметить его как прочитанный?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Нет'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Да'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (choice == true) {
          await _markReadAndExit();
        } else if (choice == false) {
          if (!context.mounted) return;
          Navigator.of(context).pop();
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) {
          _horizontalDragDx += details.delta.dx;
        },
        onHorizontalDragEnd: (details) {
          final velocityX = details.velocity.pixelsPerSecond.dx;
          final draggedRightEnough = _horizontalDragDx > 80;
          final fastEnough = velocityX > 900;
          _horizontalDragDx = 0;
          if (draggedRightEnough && fastEnough) {
            Navigator.of(context).maybePop();
          }
        },
        onHorizontalDragCancel: () => _horizontalDragDx = 0,
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(_readingText.title),
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
          ),
          body: Container(
            color: theme.colorScheme.surface,
            child: Stack(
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
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: MediaQuery.sizeOf(context).width,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...sentences.map((sentence) {
                              final spans = _buildWordSpans(sentence, context);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: RichText(
                                  text: TextSpan(children: spans),
                                ),
                              );
                            }),
                            const SizedBox(height: 500),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isLoading)
                  Container(
                    color: theme.colorScheme.scrim.withValues(alpha: 0.25),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
                      'Начальная форма: ${translation.lemma}',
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
                color: scheme.tertiary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Имя собственное',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.tertiary,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _InfoRow(label: 'Перевод', value: translation.translation),
          const SizedBox(height: 12),
          _InfoRow(label: 'Грамматика', value: translation.grammar),
          const SizedBox(height: 12),
          _InfoRow(label: 'Пример', value: translation.example),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isProper ? null : onSave,
              icon: const Icon(Icons.add),
              label: const Text('Добавить в словарь'),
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
