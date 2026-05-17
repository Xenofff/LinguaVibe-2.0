import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:linguavibe/config/server_config.dart';

/// Opens Telegram support via https://t.me/... (Android 11+ package visibility safe).
Future<void> launchTelegramSupport(BuildContext context) async {
  final uri = Uri.parse(ServerConfig.supportTelegramUrl);

  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть Telegram')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть Telegram')),
      );
    }
  }
}
