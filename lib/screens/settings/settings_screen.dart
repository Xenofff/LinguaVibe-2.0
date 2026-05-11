import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

// Переходим на абсолютные пути
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/models/reading_text.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiKeyController;
  bool _obscureApiKey = true;
  bool _backupBusy = false;

  @override
  void initState() {
    super.initState();
    // Безопасная инициализация контроллера
    final initialKey = context.read<AppProvider>().apiKey;
    _apiKeyController = TextEditingController(text: initialKey);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveApiKey() async {
    final appProvider = context.read<AppProvider>();
    await appProvider.setApiKey(_apiKeyController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API key saved!'),
          backgroundColor: Color(0xFF43E97B),
        ),
      );
      // Снимаем фокус с поля после сохранения
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Используем select, чтобы перестраивать только при изменении нужных полей
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ustawienia'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildSection(
            title: 'Groq API Key',
            children: [
              TextField(
                controller: _apiKeyController,
                obscureText: _obscureApiKey,
                decoration: InputDecoration(
                  hintText: 'Enter your Groq API key',
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureApiKey = !_obscureApiKey;
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.save),
                        onPressed: _saveApiKey,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                appProvider.apiKey.isEmpty
                    ? 'No API key set. Translation will not work.'
                    : 'API key is configured.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: appProvider.apiKey.isEmpty
                      ? Colors.red
                      : Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            title: 'Theme',
            children: [
              _buildThemeSelector(appProvider),
            ],
          ),
          const SizedBox(height: 12),
          _buildSection(
            title: 'Стиль плиток',
            children: [
              _buildTileStyleSelector(appProvider),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            title: 'Language Level',
            children: [
              _buildLevelSelector(appProvider),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            title: 'Карточки',
            children: [
              _buildMaxWordsSelector(appProvider),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            title: 'Резервная копия',
            children: [
              _buildBackupButtons(),
            ],
          ),
          const SizedBox(height: 32),
          _buildAboutCard(theme),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildThemeSelector(AppProvider appProvider) {
    final themes = ['system', 'light', 'dark'];
    final icons = [Icons.brightness_auto, Icons.light_mode, Icons.dark_mode];
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha:0.1)),
      ),
      child: Row(
        children: List.generate(themes.length, (index) {
          final isSelected = appProvider.themeMode == themes[index];
          return Expanded(
            child: GestureDetector(
              onTap: () => appProvider.setThemeMode(themes[index]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icons[index],
                      size: 16,
                      color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      themes[index].capitalize(),
                      style: TextStyle(
                        color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTileStyleSelector(AppProvider appProvider) {
    final theme = Theme.of(context);
    const styles = [
      ('gradient', 'Градиент'),
      ('monochrome', 'Монохром'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: styles.map((tuple) {
          final key = tuple.$1;
          final label = tuple.$2;
          final selected = appProvider.tileStyle == key;
          return Expanded(
            child: GestureDetector(
              onTap: () => appProvider.setTileStyle(key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? theme.colorScheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : theme.colorScheme.onSurface,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLevelSelector(AppProvider appProvider) {
    final levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
    final theme = Theme.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: levels.map((level) {
        final isSelected = appProvider.languageLevel == level;
        return InkWell(
          onTap: () => appProvider.setLanguageLevel(level),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? theme.colorScheme.primary : theme.dividerColor.withValues(alpha:0.2),
              ),
            ),
            child: Text(
              level,
              style: TextStyle(
                color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAboutCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha:0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Linguavibe v1.0.0',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Smart Polish Language Reader. Learn Polish through reading with AI-powered translations and SRS flashcards.',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildMaxWordsSelector(AppProvider appProvider) {
    final theme = Theme.of(context);
    final value = appProvider.maxWordsPerSession.clamp(10, 100);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Максимум слов за сеанс',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '$value',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: value.toDouble(),
            min: 10,
            max: 100,
            divisions: 9,
            label: '$value',
            onChanged: (v) =>
                appProvider.setMaxWordsPerSession(v.round()),
          ),
          Text(
            'От 10 до 100, шаг 10 (по умолчанию 20)',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildBackupButtons() {
    final theme = Theme.of(context);

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _backupBusy ? null : _exportBackup,
            icon: const Icon(Icons.upload_file),
            label: const Text('Экспортировать данные'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _backupBusy ? null : _importBackup,
            icon: const Icon(Icons.download),
            label: const Text('Импортировать данные'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Экспорт/импорт слов и текстов в JSON. При импорте дубликаты слов (по lemma) заменяются, тексты (по title+content) пропускаются.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _backupBusy = true);
    try {
      final db = await DatabaseService.getInstance();
      final words = await db.isar.wordModels.where().findAll();
      final texts = await db.isar.readingTexts.where().findAll();

      final payload = <String, dynamic>{
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'words': words.map(_wordToJson).toList(),
        'texts': texts.map(_textToJson).toList(),
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(payload);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/linguavibe_backup.json');
      await file.writeAsString(jsonString, encoding: utf8);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'LinguaVibe backup',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка экспорта: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _backupBusy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final bytes = result.files.single.bytes;
      if (bytes == null) throw Exception('Не удалось прочитать файл.');

      final map =
          jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

      final rawWords = (map['words'] as List<dynamic>? ?? const []);
      final rawTexts = (map['texts'] as List<dynamic>? ?? const []);

      final db = await DatabaseService.getInstance();

      // Build a quick set for existing texts to avoid duplicates.
      final existingTexts = await db.isar.readingTexts.where().findAll();
      final existingTextKeys = existingTexts
          .map((t) => '${t.title}|||${t.content}')
          .toSet();

      int importedWords = 0;
      int importedTexts = 0;

      await db.isar.writeTxn(() async {
        for (final item in rawWords) {
          final w = _wordFromJson(item as Map<String, dynamic>);
          await db.isar.wordModels.put(w);
          importedWords++;
        }

        for (final item in rawTexts) {
          final t = _textFromJson(item as Map<String, dynamic>);
          final key = '${t.title}|||${t.content}';
          if (existingTextKeys.contains(key)) continue;
          t.id = 0;
          await db.isar.readingTexts.put(t);
          importedTexts++;
        }
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Импортировано: $importedWords слов, $importedTexts текстов'),
          backgroundColor: const Color(0xFF43E97B),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка импорта: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Map<String, dynamic> _wordToJson(WordModel w) => {
        'id': w.id,
        'lemma': w.lemma,
        'originalWord': w.originalWord,
        'translation': w.translation,
        'grammar': w.grammar,
        'exampleSentence': w.exampleSentence,
        'contextSentence': w.contextSentence,
        'box': w.box,
        'nextReview': w.nextReview.toIso8601String(),
        'reviewCount': w.reviewCount,
        'createdAt': w.createdAt.toIso8601String(),
        'updatedAt': w.updatedAt.toIso8601String(),
        'isMastered': w.isMastered,
      };

  WordModel _wordFromJson(Map<String, dynamic> json) {
    final w = WordModel()
      ..lemma = (json['lemma'] ?? '').toString()
      ..originalWord = (json['originalWord'] ?? '').toString()
      ..translation = (json['translation'] ?? '').toString()
      ..grammar = (json['grammar'] ?? '').toString()
      ..exampleSentence = (json['exampleSentence'] ?? '').toString()
      ..contextSentence = (json['contextSentence'] ?? '').toString()
      ..box = (json['box'] ?? 0) as int
      ..reviewCount = (json['reviewCount'] ?? 0) as int
      ..isMastered = (json['isMastered'] ?? false) == true;

    w.nextReview = _parseDate(json['nextReview']) ?? DateTime.now();
    w.createdAt = _parseDate(json['createdAt']) ?? DateTime.now();
    w.updatedAt = _parseDate(json['updatedAt']) ?? DateTime.now();

    // Keep id if present (Isar will upsert by id), but we rely on unique index (lemma) in DB layer.
    final id = json['id'];
    if (id is int) w.id = id;
    return w;
  }

  Map<String, dynamic> _textToJson(ReadingText t) => {
        'id': t.id,
        'title': t.title,
        'content': t.content,
        'createdAt': t.createdAt.toIso8601String(),
        'isRead': t.isRead,
      };

  ReadingText _textFromJson(Map<String, dynamic> json) {
    final t = ReadingText()
      ..title = (json['title'] ?? '').toString()
      ..content = (json['content'] ?? '').toString()
      ..isRead = (json['isRead'] ?? false) == true;

    t.createdAt = _parseDate(json['createdAt']) ?? DateTime.now();
    final id = json['id'];
    if (id is int) t.id = id;
    return t;
  }

  DateTime? _parseDate(dynamic v) {
    try {
      if (v == null) return null;
      return DateTime.parse(v.toString());
    } catch (_) {
      return null;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}