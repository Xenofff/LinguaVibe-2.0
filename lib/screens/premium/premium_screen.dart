import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/premium/yookassa_payment_stub_screen.dart';

const String _iosPremiumProductId = 'com.linguavibe.premium_monthly';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  bool _iosStoreLoading = false;
  String? _iosStoreMessage;

  @override
  void initState() {
    super.initState();
    if (Platform.isIOS) {
      _purchaseSub =
          InAppPurchase.instance.purchaseStream.listen(_onIosPurchases);
    }
  }

  @override
  void dispose() {
    unawaited(_purchaseSub?.cancel());
    super.dispose();
  }

  Future<void> _onIosPurchases(List<PurchaseDetails> purchases) async {
    final app = context.read<AppProvider>();
    for (final p in purchases) {
      if (p.productID != _iosPremiumProductId) continue;

      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await app.setPremium(true);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Подписка активирована'),
                backgroundColor: Color(0xFF43E97B),
              ),
            );
          }
          break;
        case PurchaseStatus.error:
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Ошибка: ${p.error?.message ?? 'неизвестно'}'),
                backgroundColor: Colors.red,
              ),
            );
          }
          break;
        case PurchaseStatus.canceled:
          break;
        case PurchaseStatus.pending:
          break;
      }

      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
  }

  Future<void> _iosBuy() async {
    setState(() {
      _iosStoreLoading = true;
      _iosStoreMessage = null;
    });
    try {
      final available = await InAppPurchase.instance.isAvailable();
      if (!available) {
        setState(() => _iosStoreMessage = 'Магазин недоступен. Проверьте настройки устройства.');
        return;
      }

      final response = await InAppPurchase.instance.queryProductDetails(
        {_iosPremiumProductId},
      );

      if (response.error != null) {
        setState(() => _iosStoreMessage = response.error!.message);
        return;
      }
      if (response.notFoundIDs.isNotEmpty) {
        setState(() {
          _iosStoreMessage =
              'Товар пока не настроен в App Store Connect (ID: $_iosPremiumProductId).';
        });
        return;
      }
      if (response.productDetails.isEmpty) {
        setState(() => _iosStoreMessage = 'Товар не найден.');
        return;
      }

      final product = response.productDetails.first;
      final param = PurchaseParam(productDetails: product);
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      if (mounted) {
        setState(() => _iosStoreMessage = '$e');
      }
    } finally {
      if (mounted) setState(() => _iosStoreLoading = false);
    }
  }

  Future<void> _iosRestore() async {
    setState(() {
      _iosStoreLoading = true;
      _iosStoreMessage = null;
    });
    try {
      await InAppPurchase.instance.restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Запрос на восстановление отправлен')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _iosStoreMessage = '$e');
      }
    } finally {
      if (mounted) setState(() => _iosStoreLoading = false);
    }
  }

  void _androidPayStub() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Оплата временно недоступна, скоро откроем'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIos = Platform.isIOS;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Премиум'),
        actions: [
          if (!isIos)
            IconButton(
              tooltip: 'Тест: страница оплаты (WebView)',
              icon: const Icon(Icons.open_in_browser),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const YooKassaPaymentStubScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.auto_awesome, size: 56, color: scheme.primary),
          const SizedBox(height: 16),
          Text(
            'LinguaVibe Премиум',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (isIos)
            Text(
              'Оформите подписку в App Store и получите полный доступ к функциям приложения.',
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            )
          else
            Text(
              'Оформите подписку за 349 ₽ в месяц и получите полный доступ.',
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 32),
          _benefitTile(
            theme,
            Icons.translate,
            'Безлимитные переводы слов',
            'Нажимайте на слова в тексте без дневного лимита.',
          ),
          const SizedBox(height: 16),
          _benefitTile(
            theme,
            Icons.link,
            'Безлимитный импорт текстов',
            'Импортируйте статьи по сколько угодно ссылок в день.',
          ),
          const SizedBox(height: 16),
          _benefitTile(
            theme,
            Icons.favorite_outline,
            'Поддержка разработки',
            'Помогаете развивать приложение и новые функции.',
          ),
          const SizedBox(height: 32),
          if (!isIos) ...[
            Text(
              '349 ₽ / месяц',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
          if (isIos) ...[
            Text(
              '449 / месяц',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Итоговая сумма и валюта отображаются при оформлении в App Store.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Подписка продлевается автоматически, пока вы её не отмените.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
          ] else ...[
            Text(
              'Оплата через платёжного партнёра (настройка в разработке).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
          ],
          FilledButton(
            onPressed: _iosStoreLoading
                ? null
                : (isIos ? _iosBuy : _androidPayStub),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: Text(isIos ? 'Оформить подписку' : 'Оплатить 349 ₽/мес'),
          ),
          if (isIos) ...[
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: _iosStoreLoading ? null : _iosRestore,
                child: const Text('Восстановить покупку'),
              ),
            ),
          ],
          if (_iosStoreMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _iosStoreMessage!,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange),
              textAlign: TextAlign.center,
            ),
          ],
          if (_iosStoreLoading) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Widget _benefitTile(
    ThemeData theme,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
