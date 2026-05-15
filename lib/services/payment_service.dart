import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:linguavibe/config/server_config.dart';

class PaymentCreateResult {
  final String paymentId;
  final String confirmationUrl;

  const PaymentCreateResult({
    required this.paymentId,
    required this.confirmationUrl,
  });
}

class PaymentService {
  static Future<PaymentCreateResult> createPayment({
    required String userId,
    double amount = 349,
    String currency = 'RUB',
  }) async {
    final uri = Uri.parse('${ServerConfig.baseUrl}/api/payment/create');
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'X-App-Key': ServerConfig.appSecretKey,
          },
          body: jsonEncode({
            'user_id': userId,
            'amount': amount,
            'currency': currency,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      String message = 'HTTP ${response.statusCode}';
      try {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        if (err is Map && err['error'] != null) {
          message = err['error'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final paymentId = (data['payment_id'] ?? '').toString();
    final confirmationUrl = (data['confirmation_url'] ?? '').toString();

    if (paymentId.isEmpty || confirmationUrl.isEmpty) {
      throw Exception('Invalid payment response from server');
    }

    return PaymentCreateResult(
      paymentId: paymentId,
      confirmationUrl: confirmationUrl,
    );
  }
}
