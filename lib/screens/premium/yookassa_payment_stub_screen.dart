import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Заглушка WebView под будущую оплату через ЮКассу (Android).
/// URL заменим при подключении кассы.
class YooKassaPaymentStubScreen extends StatefulWidget {
  const YooKassaPaymentStubScreen({super.key});

  /// Плейсхолдер; точный checkout настроим позже.
  static final Uri stubCheckoutUri = Uri.parse('https://yookassa.ru/');

  @override
  State<YooKassaPaymentStubScreen> createState() =>
      _YooKassaPaymentStubScreenState();
}

class _YooKassaPaymentStubScreenState extends State<YooKassaPaymentStubScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(YooKassaPaymentStubScreen.stubCheckoutUri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Оплата'),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
