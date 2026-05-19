import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// WebView checkout for YooKassa redirect flow (Android).
class YooKassaPaymentStubScreen extends StatefulWidget {
  const YooKassaPaymentStubScreen({
    super.key,
    required this.confirmationUrl,
  });

  final String confirmationUrl;

  static const String paymentSuccessScheme = 'linguavibe://payment-success';

  static const List<String> _allowedHosts = [
    'yookassa.ru',
    'www.yookassa.ru',
    'm.yookassa.ru',
    'yandex.ru',
    'www.yandex.ru',
    'money.yandex.ru',
  ];

  @override
  State<YooKassaPaymentStubScreen> createState() =>
      _YooKassaPaymentStubScreenState();
}

class _YooKassaPaymentStubScreenState extends State<YooKassaPaymentStubScreen> {
  late final WebViewController _controller;
  bool _handledSuccess = false;

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;

    if (uri.scheme == 'linguavibe') {
      if (request.url.startsWith(YooKassaPaymentStubScreen.paymentSuccessScheme)) {
        _completePayment();
        return NavigationDecision.prevent;
      }
      return NavigationDecision.navigate;
    }

    if (uri.scheme == 'https' &&
        YooKassaPaymentStubScreen._allowedHosts.contains(uri.host)) {
      return NavigationDecision.navigate;
    }

    return NavigationDecision.prevent;
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onUrlChange: (change) {
            final url = change.url;
            if (url != null &&
                url.startsWith(YooKassaPaymentStubScreen.paymentSuccessScheme)) {
              _completePayment();
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.confirmationUrl));
  }

  void _completePayment() {
    if (_handledSuccess || !mounted) return;
    _handledSuccess = true;
    Navigator.of(context).pop(true);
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
