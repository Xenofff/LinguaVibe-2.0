import 'package:flutter/material.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/screens/reader/reading_list_screen.dart';
import 'package:linguavibe/screens/dictionary/dictionary_screen.dart';
import 'package:linguavibe/screens/flashcards/flashcards_screen.dart';
import 'package:linguavibe/screens/settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<DatabaseService>? _dbFuture; // Сделал nullable для безопасности
  int _totalWords = 0;
  int _wordsDue = 0;

  @override
  void initState() {
    super.initState();
    // Инициализируем получение экземпляра БД
    _dbFuture = DatabaseService.getInstance();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (_dbFuture == null) return;

    final db = await _dbFuture!;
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

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Linguavibe',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Learn Polish through reading',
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
                      title: 'Czytaj',
                      subtitle: 'Read Polish texts',
                      icon: Icons.menu_book,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF8B85FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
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
                      title: 'Słownik',
                      subtitle: '$_totalWords words saved',
                      icon: Icons.book,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6584), Color(0xFFFF8BA0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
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
                      title: 'Ucz się',
                      subtitle: _wordsDue > 0
                          ? '$_wordsDue words to review'
                          : 'No words due',
                      icon: Icons.school,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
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
                      title: 'Ustawienia',
                      subtitle: 'API, theme, level',
                      icon: Icons.settings,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFA709A), Color(0xFFFEE140)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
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
            ],
          ),
        ),
      ),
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
            label: 'Total Words',
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha:0.3),
          ),
          _StatItem(
            value: '$_wordsDue',
            label: 'Due for Review',
          ),
        ],
      ),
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
  final VoidCallback onTap;

  const _MenuButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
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
            gradient: gradient,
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