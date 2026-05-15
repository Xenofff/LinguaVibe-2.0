import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/screens/reader/reading_list_screen.dart';
import 'package:linguavibe/screens/dictionary/dictionary_screen.dart';
import 'package:linguavibe/screens/flashcards/flashcards_screen.dart';
import 'package:linguavibe/screens/settings/settings_screen.dart';
import 'package:linguavibe/screens/premium/premium_screen.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/utils/learning_language.dart';

/// Порядок по алфавиту на русском: Английский, Испанский, Немецкий, Польский, Французский
const List<LearningLanguage> _learningLanguagesSortedRu = [
  LearningLanguage.english,
  LearningLanguage.spanish,
  LearningLanguage.german,
  LearningLanguage.polish,
  LearningLanguage.french,
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LearningLanguage? _statsLanguage;
  int _totalWords = 0;
  int _wordsDue = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.watch<AppProvider>().learningLanguage;
    if (_statsLanguage != lang) {
      _statsLanguage = lang;
      _loadStats();
    }
  }

  Future<void> _loadStats() async {
    final db = await DatabaseService.getInstance();
    final total = await db.getTotalWords();
    final due = await db.getWordsDueCount();

    if (mounted) {
      setState(() {
        _totalWords = total;
        _wordsDue = due;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = context.watch<AppProvider>();
    final lang = app.learningLanguage;
    final monochrome = app.tileStyle == 'monochrome';
    final primary = theme.colorScheme.primary;
    final monoA = Color.lerp(primary, Colors.white, 0.10)!;
    final monoB = Color.lerp(primary, Colors.white, 0.22)!;
    final monoC = Color.lerp(primary, Colors.white, 0.34)!;
    final monoD = Color.lerp(primary, Colors.white, 0.46)!;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'LinguaVibe',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showLanguagePicker(app),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        lang.flag,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Изучение языков через чтение',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              _buildStats(),
              const SizedBox(height: 32),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _MenuButton(
                      title: lang.homeReadTitle,
                      subtitle: 'Читать',
                      icon: Icons.menu_book,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF8B85FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      colorOverride: monochrome ? monoA : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReadingListScreen(),
                          ),
                        ).then((_) => _loadStats());
                      },
                    ),
                    _MenuButton(
                      title: lang.homeDictionaryTitle,
                      subtitle: 'Словарь',
                      icon: Icons.book,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6584), Color(0xFFFF8BA0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      colorOverride: monochrome ? monoB : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DictionaryScreen(),
                          ),
                        ).then((_) => _loadStats());
                      },
                    ),
                    _MenuButton(
                      title: lang.homeStudyTitle,
                      subtitle: 'Учиться',
                      icon: Icons.school,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      colorOverride: monochrome ? monoC : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FlashcardsScreen(),
                          ),
                        ).then((_) => _loadStats());
                      },
                    ),
                    _MenuButton(
                      title: lang.homeSettingsTitle,
                      subtitle: 'Настройки',
                      icon: Icons.settings,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFA709A), Color(0xFFFEE140)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      colorOverride: monochrome ? monoD : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!app.isPremium)
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PremiumScreen(),
                        ),
                      );
                    },
                    child: const Text('✨ Премиум'),
                  ),
                )
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          '✨ Премиум',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLanguagePicker(AppProvider app) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Язык обучения',
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ..._learningLanguagesSortedRu.map((lang) {
                  final isSelected = app.learningLanguage == lang;
                  return ListTile(
                    onTap: () async {
                      await app.setLearningLanguage(lang);
                      if (!mounted) return;
                      Navigator.pop(context);
                    },
                    leading:
                        Text(lang.flag, style: const TextStyle(fontSize: 22)),
                    title: Text(lang.nameRu),
                    trailing: isSelected
                        ? Icon(Icons.check, color: theme.colorScheme.primary)
                        : null,
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStats() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFFFF6584)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            value: '$_totalWords',
            label: 'Слов изучено',
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha:0.3),
          ),
          _StatItem(
            value: '$_wordsDue',
            label: 'На повторение',
          ),
          if (context.watch<AppProvider>().streakDays >= 1) ...[
            Container(
              width: 1,
              height: 40,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            _StreakItem(
              value: context.watch<AppProvider>().streakDays,
            ),
          ],
        ],
      ),
    );
  }
}

class _StreakItem extends StatelessWidget {
  final int value;

  const _StreakItem({required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '🔥 $value',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'дней',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;

  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha:0.8),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final Color? colorOverride;
  final VoidCallback onTap;

  const _MenuButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    this.colorOverride,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: colorOverride == null ? gradient : null,
            color: colorOverride,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha:0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}