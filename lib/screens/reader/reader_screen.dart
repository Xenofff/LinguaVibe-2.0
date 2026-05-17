import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/services/tts_service.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/models/grok_translation_response.dart';
import 'package:linguavibe/utils/learning_language.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';
import 'package:linguavibe/widgets/tts_setup_dialog.dart';
import 'package:linguavibe/widgets/subscription_dialogs.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final TextEditingController _textController = TextEditingController();
  List<String> _sentences = [];
  bool _isReading = false;
  bool _isLoading = false;

  DatabaseService? _db;
  final TtsService _tts = TtsService();
  double _horizontalDragDx = 0;

  @override
  void initState() {
    super.initState();
    _initDb();
  }

  Future<void> _initDb() async {
    final dbInstance = await DatabaseService.getInstance();
    if (mounted) {
      setState(() {
        _db = dbInstance;
      });
    }
  }

  void _startReading() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final sentenceEndings = RegExp(r'[.!?]+');
    final rawSentences = text.split(sentenceEndings);
    _sentences = rawSentences
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (_sentences.isEmpty) {
      _sentences = [text];
    }

    setState(() {
      _isReading = true;
    });
  }

  void _backToInput() {
    setState(() {
      _isReading = false;
    });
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
            await context.read<AppProvider>().recordStudyActivity();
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isReading ? 'Reader' : 'Czytaj'),
        leading: _isReading
            ? IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _backToInput,
        )
            : null,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) {
          _horizontalDragDx += details.delta.dx;
        },
        onHorizontalDragEnd: (details) {
          final velocityX = details.velocity.pixelsPerSecond.dx;
          final draggedRightEnough = _horizontalDragDx > 80;
          final fastEnough = velocityX > 900;
          _horizontalDragDx = 0;
          if (_isReading && draggedRightEnough && fastEnough) {
            _backToInput();
          }
        },
        onHorizontalDragCancel: () => _horizontalDragDx = 0,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _isReading
                ? _buildReaderView()
                : _buildInputView(),
      ),
    );
  }

  Widget _buildInputView() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Вставь текст ниже',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TextField(
              controller: _textController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: 'Вставь текст ...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _startReading,
            child: const Text('Start Reading'),
          ),
        ],
      ),
    );
  }

  Widget _buildReaderView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _sentences.map((sentence) {
          final words = sentence.split(RegExp(r'\s+'));
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: words.map((word) {
                final cleanWord = word.replaceAll(
                    RegExp(r'[^\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ-]'), '');
                if (cleanWord.isEmpty) {
                  return Text(
                    word,
                    style: Theme.of(context).textTheme.bodyLarge,
                  );
                }
                return GestureDetector(
                  onTap: () => _onWordTap(cleanWord, sentence.trim()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.08), // Заменили withOpacity
                    ),
                    child: Text(
                      cleanWord,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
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
                      'Лемма: ${translation.lemma}',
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
              label: const Text('+ Добавить в словарь'),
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