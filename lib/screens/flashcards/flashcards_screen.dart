import 'package:flutter/material.dart';
import 'dart:math';
import 'package:provider/provider.dart';

// Переходим на абсолютные пути проекта
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/services/tts_service.dart';
import 'package:linguavibe/providers/app_provider.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen>
    with SingleTickerProviderStateMixin {
  Future<DatabaseService>? _dbFuture;
  List<WordModel> _dueWords = [];
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isLoading = true;
  bool _isCompleted = false;

  late AnimationController _animationController;
  late Animation<double> _animation;
  final TtsService _tts = TtsService();

  @override
  void initState() {
    super.initState();
    // Новая логика инициализации синглтона
    _dbFuture = DatabaseService.getInstance();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _loadDueWords();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadDueWords() async {
    if (_dbFuture == null) return;

    setState(() => _isLoading = true);

    final maxWords = context.read<AppProvider>().maxWordsPerSession;
    final db = await _dbFuture!;
    final words = await db.getWordsDueForReview();
    final session = List<WordModel>.from(words);
    session.shuffle();
    final limited =
        session.length > maxWords ? session.sublist(0, maxWords) : session;

    if (mounted) {
      setState(() {
        _dueWords = limited;
        _isLoading = false;
        _currentIndex = 0;
        _isFlipped = false;
        _isCompleted = _dueWords.isEmpty;
      });
    }
  }

  void _flipCard() {
    if (_animationController.isAnimating) return;

    if (_isFlipped) {
      _animationController.reverse();
    } else {
      _animationController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  Future<void> _rateWord(bool easy) async {
    if (_dbFuture == null || _dueWords.isEmpty) return;

    final db = await _dbFuture!;
    final word = _dueWords[_currentIndex];

    // Логика интервальных повторений (Leitner System)
    if (easy) {
      word.box = (word.box + 1).clamp(0, 5);
    } else {
      word.box = (word.box - 1).clamp(0, 5);
    }

    word.reviewCount++;
    word.updatedAt = DateTime.now();

    final intervals = [
      const Duration(minutes: 5),
      const Duration(hours: 4),
      const Duration(days: 1),
      const Duration(days: 3),
      const Duration(days: 7),
      const Duration(days: 14),
    ];

    word.nextReview = DateTime.now().add(intervals[word.box]);

    if (word.box >= 5) {
      word.isMastered = true;
    }

    await db.saveWord(word);

    if (_currentIndex < _dueWords.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
        _animationController.reset();
      });
    } else {
      setState(() => _isCompleted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ucz się'),
        actions: [
          if (_dueWords.isNotEmpty && !_isCompleted)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_currentIndex + 1}/${_dueWords.length}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _isCompleted
          ? _buildCompletedView()
          : _buildFlashcardView(),
    );
  }

  Widget _buildCompletedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 100,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Świetna robota!',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'Przejrzałeś wszystkie zaplanowane słowa.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _loadDueWords,
              icon: const Icon(Icons.refresh),
              label: const Text('Sprawdź ponownie'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcardView() {
    final word = _dueWords[_currentIndex];
    final theme = Theme.of(context);

    return Column(
      children: [
        LinearProgressIndicator(
          value: (_currentIndex + 1) / _dueWords.length,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: GestureDetector(
            onTap: _flipCard,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                final double value = _animation.value;
                final bool isFront = value < 0.5;

                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(value * pi),
                  child: isFront
                      ? _buildCardSide(word.lemma, 'Tap to flip', theme, true)
                      : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(pi),
                    child: _buildCardSide(word.translation, word.grammar, theme, false, example: word.exampleSentence),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_isFlipped) _buildActionButtons(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCardSide(String title, String subtitle, ThemeData theme, bool isFront, {String? example}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: isFront ? theme.colorScheme.primary : theme.colorScheme.secondary,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (example != null && example.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '"$example"',
              style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
          ],
          if (isFront) ...[
            const SizedBox(height: 12),
            IconButton(
              icon: const Icon(Icons.volume_up),
              onPressed: () => _tts.speak(title),
              color: theme.colorScheme.primary,
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _rateWord(false),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orange,
                side: const BorderSide(color: Colors.orange),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Hard'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _rateWord(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF43E97B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Easy'),
            ),
          ),
        ],
      ),
    );
  }
}