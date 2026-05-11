import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/home/home_screen.dart';
import 'package:linguavibe/utils/learning_language.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page >= 2) return;
    _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _start() async {
    final app = context.read<AppProvider>();
    await app.completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = context.watch<AppProvider>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    const _OnboardingPage(
                      icon: Icons.menu_book_outlined,
                      title: 'Читай тексты на изучаемом языке',
                      description:
                          'Добавляй тексты и читай их. Отмечай прочитанные — так прогресс сохраняется.',
                    ),
                    const _OnboardingPage(
                      icon: Icons.touch_app_outlined,
                      title: 'Тапай на слова для перевода',
                      description:
                          'Нажимай на слово — получай перевод, грамматику и пример. Сохраняй в словарь.',
                    ),
                    _OnboardingLanguagePage(
                      language: app.learningLanguage,
                      onSelect: app.setLearningLanguage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 18 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _page < 2 ? _next : null,
                      child: const Text('Далее'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _page == 2 ? _start : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Начать'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 88,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _OnboardingLanguagePage extends StatelessWidget {
  final LearningLanguage language;
  final Future<void> Function(LearningLanguage) onSelect;

  const _OnboardingLanguagePage({
    required this.language,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.style_outlined,
            size: 88,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Повторяй слова через карточки',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Выбери язык обучения — его можно сменить позже на главном экране.',
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ...LearningLanguage.values.map((l) {
            final selected = l == language;
            return ListTile(
              onTap: () => onSelect(l),
              leading: Text(l.flag, style: const TextStyle(fontSize: 22)),
              title: Text(l.nameRu),
              trailing: selected
                  ? Icon(Icons.check, color: theme.colorScheme.primary)
                  : null,
            );
          }),
        ],
      ),
    );
  }
}

