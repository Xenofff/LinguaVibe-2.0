import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const String googleTtsPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=com.google.android.tts';

Future<void> showTtsSetupDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);

      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Синтез речи не настроен'),
        content: SingleChildScrollView(
          child: Text(
            'Для работы озвучки на вашем устройстве должен быть установлен движок синтеза речи и скачан пакет выбранного языка (например, Польского).\n\n'
            'Если у вас смартфон Tecno/Infinix или язык не скачан по умолчанию:\n'
            '1. Установите или обновите Речевые сервисы от Google.\n'
            '2. Перейдите в Настройки телефона -> Язык и ввод -> Синтез речи -> Установка голосовых данных и скачайте нужный язык.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () async {
              final uri = Uri.parse(googleTtsPlayStoreUrl);
              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Не удалось открыть Google Play'),
                    ),
                  );
                }
              }
            },
            child: const Text('Установить Google TTS'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Понятно'),
          ),
        ],
      );
    },
  );
}

/// Озвучивает текст или показывает [showTtsSetupDialog], если язык недоступен.
Future<void> speakWithTtsCheck(
  BuildContext context,
  Future<bool> Function() speak,
) async {
  final ok = await speak();
  if (!ok && context.mounted) {
    await showTtsSetupDialog(context);
  }
}
