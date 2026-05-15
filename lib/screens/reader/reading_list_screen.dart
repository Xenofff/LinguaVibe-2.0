import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:linguavibe/models/reading_text.dart';
import 'package:linguavibe/repositories/text_repository.dart';
import 'package:linguavibe/screens/reader/reader_view.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/premium/premium_screen.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';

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
    // Show CupertinoActionSheet for iOS-style options
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Добавить текст'),
        message: const Text('Выберите способ добавления текста'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context); // Close the action sheet
              _showManualEntryDialog(); // Show manual entry dialog
            },
            child: const Text('Ручной ввод'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context); // Close the action sheet
              _showUrlImportDialog(); // Show URL import dialog
            },
            child: const Text('Импорт по URL'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ),
    );
  }

  /// Shows the manual entry dialog (existing functionality)
  void _showManualEntryDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Добавить текст'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: contentController,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Содержание',
                  border: OutlineInputBorder(),
                  hintText: 'Вставьте текст на изучаемом языке…',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              final navigator = Navigator.of(dialogContext);
              final title = titleController.text.trim();
              final content = contentController.text.trim();
              if (title.isEmpty || content.isEmpty) return;

              final text = ReadingText.create(
                title: title,
                content: content,
              );
              await _repository.saveText(text);
              if (mounted) {
                navigator.pop();
                _loadTexts();
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  /// Shows the URL import dialog
  Future<void> _showUrlImportDialog() async {
    final urlController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Импорт по URL'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: 'URL статьи',
                  hintText: 'https://example.com/article',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 16),
              if (errorMessage != null)
                Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: isLoading
                ? null
                : () async {
                    final navigator = Navigator.of(dialogContext);
                    final url = urlController.text.trim();
                    if (url.isEmpty) {
                      if (!mounted) return;
                      setState(() {
                        errorMessage = 'Укажите URL';
                      });
                      return;
                    }

                    setState(() {
                      isLoading = true;
                      errorMessage = null;
                    });

                    try {
                      final app = context.read<AppProvider>();
                      final parsedData = await _repository.parseUrl(
                        url,
                        subscriptionService: app.subscriptionService,
                        apiKeyForLimits: app.apiKey,
                      );
                      if (parsedData == null) {
                        throw Exception('Не удалось получить данные');
                      }

                      // Close URL dialog and open manual dialog with pre-filled data
                      if (!mounted) return;
                      navigator.pop(); // Close URL dialog

                      // Show manual entry dialog with pre-filled data
                      if (!mounted) return;
                      _showManualEntryDialogWithData(
                        parsedData['title'] ?? '',
                        parsedData['content'] ?? '',
                      );
                    } on SubscriptionParsingLimitException {
                      if (!mounted) return;
                      setState(() => isLoading = false);
                      navigator.pop();
                      if (!mounted) return;
                      await showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Лимит импорта'),
                          content: const Text(
                            'Достигнут дневной лимит импорта текстов по URL. Оформите Премиум для безлимитного импорта или добавьте свой ключ API Groq в настройках.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Отмена'),
                            ),
                            FilledButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const PremiumScreen(),
                                  ),
                                );
                              },
                              child: const Text('Премиум'),
                            ),
                          ],
                        ),
                      );
                    } catch (e) {
                      setState(() {
                        errorMessage = 'Ошибка: ${e.toString()}';
                      });
                    } finally {
                      if (mounted) {
                        setState(() => isLoading = false);
                      }
                    }
                  },
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );
  }

  /// Shows the manual entry dialog with pre-filled data
  void _showManualEntryDialogWithData(String title, String content) {
    final titleController = TextEditingController(text: title);
    final contentController = TextEditingController(text: content);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Добавить текст'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: contentController,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Содержание',
                  border: OutlineInputBorder(),
                  hintText: 'Вставьте текст на изучаемом языке…',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              final navigator = Navigator.of(dialogContext);
              final title = titleController.text.trim();
              final content = contentController.text.trim();
              if (title.isEmpty || content.isEmpty) return;

              final text = ReadingText.create(
                title: title,
                content: content,
              );
              await _repository.saveText(text);
              if (mounted) {
                navigator.pop();
                _loadTexts();
              }
            },
            child: const Text('Сохранить'),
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

  Future<bool> _confirmDeleteText(ReadingText text) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить текст'),
        content: Text('Вы уверены, что хотите удалить "${text.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _repository.deleteText(text.id);
      if (mounted) await _loadTexts();
      return true;
    }
    return false;
  }

  Future<void> _toggleRead(ReadingText text) async {
    final app = context.read<AppProvider>();
    final updated = text.copyWith(isRead: !text.isRead);
    await _repository.saveText(updated);
    if (mounted && updated.isRead) {
      await app.recordStudyActivity();
    }
    if (mounted) await _loadTexts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Библиотека текстов'),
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
                        'Нет сохраненных текстов',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Добавь свой первый текст, нажав +',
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
                      key: Key('reading_${text.id}'),
                      direction: DismissDirection.horizontal,
                      background: Container(
                        color: const Color(0xFF43E97B),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        child: Icon(
                          text.isRead
                              ? Icons.remove_done
                              : Icons.check_circle_outline,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      secondaryBackground: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                      ),
                      confirmDismiss: (direction) async {
                        if (direction == DismissDirection.startToEnd) {
                          await _toggleRead(text);
                          return false;
                        }
                        if (direction == DismissDirection.endToStart) {
                          return _confirmDeleteText(text);
                        }
                        return false;
                      },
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
                              const Icon(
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
