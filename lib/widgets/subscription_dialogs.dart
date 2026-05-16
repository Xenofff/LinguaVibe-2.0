import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/premium/premium_screen.dart';

enum SubscriptionLimitKind { translation, parsing }

Future<void> showSubscriptionLimitDialog(
  BuildContext context, {
  required SubscriptionLimitKind kind,
}) {
  final message = kind == SubscriptionLimitKind.translation
      ? 'Вы использовали все 10 бесплатных переводов на сегодня. Перейдите на Премиум для безлимитного доступа.'
      : 'Вы использовали все 3 бесплатных импорта на сегодня. Перейдите на Премиум для безлимитного доступа.';

  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;

      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_outline, size: 36, color: scheme.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Лимит исчерпан 🔒',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Не сейчас'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(ctx).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PremiumScreen(),
                          ),
                        );
                      },
                      child: const Text('Купить Премиум'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showPremiumWelcomeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;

      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF43E97B).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 40,
                  color: Color(0xFF43E97B),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Добро пожаловать в Премиум! ✨',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Спасибо за поддержку! Теперь вам доступны:\n\n'
                '• Безлимитные переводы слов\n'
                '• Безлимитный импорт текстов\n'
                '• Приоритетная поддержка\n\n'
                'Приятного изучения языков!',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF43E97B),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Отлично!'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget? buildPremiumExpiryBanner(BuildContext context, DateTime? expiresAt) {
  if (expiresAt == null) return null;

  final daysLeft = expiresAt.difference(DateTime.now()).inDays;
  if (daysLeft < 0) return null;

  final theme = Theme.of(context);

  if (daysLeft == 0) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '📅 Подписка истекает сегодня',
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF6C63FF).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text.rich(
      TextSpan(
        style: theme.textTheme.bodyMedium,
        children: [
          const TextSpan(text: '📅 Подписка активна ещё '),
          TextSpan(
            text: '$daysLeft',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const TextSpan(text: ' дней'),
        ],
      ),
      textAlign: TextAlign.center,
    ),
  );
}

Future<void> showPremiumActiveDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final expiresAt = ctx.read<AppProvider>().subscriptionExpiresAt;
      final expiryBanner = buildPremiumExpiryBanner(ctx, expiresAt);

      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.verified, size: 40, color: scheme.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Ваш Премиум активен ✨',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Вам доступны все премиум возможности:\n\n'
                '• Безлимитные переводы слов\n'
                '• Безлимитный импорт текстов\n'
                '• Поддержка всех языков\n\n'
                'Спасибо что поддерживаете разработку!',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              if (expiryBanner != null) ...[
                const SizedBox(height: 16),
                expiryBanner,
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Закрыть'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
