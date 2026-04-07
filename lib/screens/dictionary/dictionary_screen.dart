import 'package:flutter/material.dart';
import 'package:linguavibe/services/database_service.dart';
import 'package:linguavibe/models/word_model.dart';
import 'package:linguavibe/services/tts_service.dart';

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
            title: Text(
              word.lemma,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(word.translation),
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
}