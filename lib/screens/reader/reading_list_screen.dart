import 'package:flutter/material.dart';
import 'package:linguavibe/models/reading_text.dart';
import 'package:linguavibe/repositories/text_repository.dart';
import 'package:linguavibe/screens/reader/reader_view.dart';

class ReadingListScreen extends StatefulWidget {
  const ReadingListScreen({super.key});

  @override
  State<ReadingListScreen> createState() => _ReadingListScreenState();
}

class _ReadingListScreenState extends State<ReadingListScreen> {
  final TextRepository _repository = TextRepository();
  List<ReadingText> _texts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTexts();
  }

  Future<void> _loadTexts() async {
    final texts = await _repository.getAllTexts();
    if (mounted) {
      setState(() {
        _texts = texts;
        _isLoading = false;
      });
    }
  }

  void _openAddDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dodaj nowy tekst'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Tytuł',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: contentController,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Treść',
                  border: OutlineInputBorder(),
                  hintText: 'Wklej tutaj tekst po polsku...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () async {
              final title = titleController.text.trim();
              final content = contentController.text.trim();
              if (title.isEmpty || content.isEmpty) return;

              final text = ReadingText.create(
                title: title,
                content: content,
              );
              await _repository.saveText(text);
              if (mounted) {
                Navigator.pop(context);
                _loadTexts();
              }
            },
            child: const Text('Zapisz'),
          ),
        ],
      ),
    );
  }

  void _openText(ReadingText text) async {
    // Ждем (await), пока пользователь закроет экран чтения
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderView(readingText: text),
      ),
    );
    // Как только вернулись — обновляем список из базы
    _loadTexts();
  }

  Future<void> _deleteText(ReadingText text) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usuń tekst'),
        content: Text('Czy na pewno chcesz usunąć "${text.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _repository.deleteText(text.id);
      _loadTexts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biblioteka tekstów'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _texts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Brak zapisanych tekstów',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dodaj swój pierwszy tekst, naciskając +',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[500],
                            ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _texts.length,
                  itemBuilder: (context, index) {
                    final text = _texts[index];
                    final preview = text.content.length > 100
                        ? '${text.content.substring(0, 100)}...'
                        : text.content;

                    return Dismissible(
                      key: Key(text.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                      ),
                      confirmDismiss: (_) =>
                          _deleteText(text).then((_) => null),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            Icons.menu_book,
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          text.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: text.isRead ? Colors.grey[600] : null,
                          ),
                        ),
                        subtitle: Text(
                          preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: text.isRead
                                ? Colors.grey[400]
                                : Colors.grey[600],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (text.isRead)
                              Icon(
                                Icons.check_circle_outline,
                                color: Colors.green,
                                size: 18,
                              ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () => _openText(text),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
