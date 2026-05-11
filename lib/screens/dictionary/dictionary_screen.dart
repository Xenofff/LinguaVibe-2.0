import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/services/tts_service.dart';
import 'package:linguavibe/utils/learning_language.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TtsService _tts = TtsService();
  DatabaseService? _db;
  List<WordModel> _words = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initDb();
  }

  Future<void> _initDb() async {
    _db = await DatabaseService.getInstance();
    _loadWords();
  }

  Future<void> _loadWords() async {
    if (_db == null) return;
    setState(() => _isLoading = true);

    final words = await _db!.getAllWords(
      searchQuery: _searchController.text.isEmpty ? null : _searchController.text,
    );

    if (mounted) {
      setState(() {
        _words = words;
        _isLoading = false;
      });
    }
  }

  Future<void> _showAddWordSheet() async {
    if (_db == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: _AddWordSheet(
            database: _db!,
            onSaved: () {
              Navigator.pop(sheetContext);
              _loadWords();
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Słownik'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Szukaj słowa...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => _loadWords(),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _words.isEmpty
          ? _buildEmptyState()
          : _buildWordsList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _db == null ? null : _showAddWordSheet,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.book_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isEmpty
                ? 'Twój słownik jest pusty'
                : 'Nie znaleziono słowa',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildWordsList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _words.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final word = _words[index];
        return Card(
          child: ListTile(
            onTap: () => _showEditWordSheet(word),
            title: Text(
              word.lemma,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              word.exampleSentence.isNotEmpty
                  ? '${word.translation}\n${word.exampleSentence}'
                  : word.translation,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.volume_up, size: 20),
                  onPressed: () => _tts.speak(word.lemma),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => _deleteWord(word.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteWord(int id) async {
    if (_db == null) return;
    await _db!.deleteWord(id);
    _loadWords();
  }

  Future<void> _showEditWordSheet(WordModel word) async {
    if (_db == null) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: _EditWordSheet(
            database: _db!,
            word: word,
            onSaved: () {
              Navigator.pop(sheetContext);
              _loadWords();
            },
          ),
        );
      },
    );
  }
}

class _AddWordSheet extends StatefulWidget {
  final DatabaseService database;
  final VoidCallback onSaved;

  const _AddWordSheet({
    required this.database,
    required this.onSaved,
  });

  @override
  State<_AddWordSheet> createState() => _AddWordSheetState();
}

class _AddWordSheetState extends State<_AddWordSheet> {
  final TextEditingController _polishController = TextEditingController();
  final TextEditingController _translationController = TextEditingController();
  final TextEditingController _exampleController = TextEditingController();
  bool _generating = false;
  bool _generatingExample = false;
  bool _saving = false;

  @override
  void dispose() {
    _polishController.dispose();
    _translationController.dispose();
    _exampleController.dispose();
    super.dispose();
  }

  Future<void> _generateTranslation() async {
    final app = context.read<AppProvider>();
    if (!app.grokApiService.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ustaw klucz API Groq w Ustawieniach.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final polish = _polishController.text.trim();
    if (polish.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wpisz słowo po polsku.')),
      );
      return;
    }

    setState(() => _generating = true);
    try {
      final translation = await app.grokApiService.translatePolishHeadwordToRussian(
        polishWord: polish,
        level: app.languageLevel,
      );
      if (!mounted) return;
      _translationController.text = translation;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _generateExample() async {
    final app = context.read<AppProvider>();
    if (!app.grokApiService.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ustaw klucz API Groq w Ustawieniach.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final lemma = _polishController.text.trim();
    if (lemma.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wpisz słowo po polsku.')),
      );
      return;
    }

    setState(() => _generatingExample = true);
    try {
      final langName =
          _learningLanguageHumanName(app.learningLanguage);
      final example = await app.grokApiService.generateExampleSentence(
        headword: lemma,
        learningLanguageName: langName,
        level: app.languageLevel,
      );
      if (!mounted) return;
      _exampleController.text = example;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingExample = false);
    }
  }

  Future<void> _saveWord() async {
    final lemma = _polishController.text.trim();
    final translation = _translationController.text.trim();
    if (lemma.isEmpty || translation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uzupełnij oba pola.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final word = WordModel.create(
        lemma: lemma,
        originalWord: lemma,
        translation: translation,
        grammar: '',
        exampleSentence: _exampleController.text.trim(),
        contextSentence: '',
      );
      await widget.database.saveWord(word);
      if (!mounted) return;
      await context.read<AppProvider>().recordStudyActivity();
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd zapisu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return CupertinoPopupSurface(
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                  'Nowe słowo',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Słowo po polsku',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8E8E9A),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CupertinoTextField(
                        controller: _polishController,
                        placeholder: 'np. czytać',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.shade300,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: primary.withValues(alpha: 0.12),
                      onPressed: _generating ? null : _generateTranslation,
                      child: _generating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CupertinoActivityIndicator(),
                            )
                          : Text(
                              'Generuj',
                              style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tłumaczenie',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8E8E9A),
                  ),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _translationController,
                  placeholder: 'np. читать',
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.shade300,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Пример использования',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8E8E9A),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CupertinoTextField(
                        controller: _exampleController,
                        placeholder: 'np. ...',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.shade300,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: primary.withValues(alpha: 0.12),
                      onPressed: _generatingExample ? null : _generateExample,
                      child: _generatingExample
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CupertinoActivityIndicator(),
                            )
                          : Text(
                              'Generuj',
                              style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Anuluj'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: CupertinoButton.filled(
                        onPressed: _saving ? null : _saveWord,
                        child: _saving
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white,
                              )
                            : const Text('Dodaj'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _learningLanguageHumanName(LearningLanguage language) {
  switch (language) {
    case LearningLanguage.polish:
      return 'Polish';
    case LearningLanguage.spanish:
      return 'Spanish';
    case LearningLanguage.german:
      return 'German';
    case LearningLanguage.french:
      return 'French';
    case LearningLanguage.english:
      return 'English';
  }
}

class _EditWordSheet extends StatefulWidget {
  final DatabaseService database;
  final WordModel word;
  final VoidCallback onSaved;

  const _EditWordSheet({
    required this.database,
    required this.word,
    required this.onSaved,
  });

  @override
  State<_EditWordSheet> createState() => _EditWordSheetState();
}

class _EditWordSheetState extends State<_EditWordSheet> {
  late final TextEditingController _translationController;
  late final TextEditingController _exampleController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _translationController =
        TextEditingController(text: widget.word.translation);
    _exampleController =
        TextEditingController(text: widget.word.exampleSentence);
  }

  @override
  void dispose() {
    _translationController.dispose();
    _exampleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final translation = _translationController.text.trim();
    final example = _exampleController.text.trim();
    if (translation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Перевод не может быть пустым.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      widget.word.translation = translation;
      widget.word.exampleSentence = example;
      widget.word.updatedAt = DateTime.now();
      await widget.database.saveWord(widget.word);
      if (!mounted) return;
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Błąd zapisu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPopupSurface(
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                  widget.word.lemma,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Перевод',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8E8E9A),
                  ),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _translationController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Пример',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8E8E9A),
                  ),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _exampleController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Отмена'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: CupertinoButton.filled(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white,
                              )
                            : const Text('Сохранить'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}