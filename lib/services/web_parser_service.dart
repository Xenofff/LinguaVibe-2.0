import 'package:http/http.dart' as http;
import 'package:html/parser.dart' show parse;
import 'package:html/dom.dart';
import 'package:linguavibe/services/subscription_exceptions.dart';
import 'package:linguavibe/services/subscription_service.dart';

class WebParserService {
  /// Parses a URL to extract title and content
  /// Returns a map with 'title' and 'content' keys, or null if parsing fails
  Future<Map<String, String>?> parseUrl(
    String url, {
    SubscriptionService? subscriptionService,
    String apiKeyForLimits = '',
  }) async {
    if (subscriptionService != null) {
      await subscriptionService.assertCanParseUrl(apiKeyForLimits.trim());
    }
    try {
      // Validate URL
      if (!_isValidUrl(url)) {
        throw Exception('Invalid URL format');
      }

      // Fetch the webpage
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/14.0 Mobile/15E148 Safari/604.1',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Failed to load page: ${response.statusCode}');
      }

      // Parse HTML
      final document = parse(response.body);

      // Extract title
      String? title = _extractTitle(document);
      if (title == null || title.isEmpty) {
        throw Exception('Could not extract title');
      }

      // Extract content from paragraphs
      String content = _extractContent(document);
      if (content.isEmpty) {
        throw Exception('Could not extract content');
      }

      if (subscriptionService != null) {
        await subscriptionService.recordSuccessfulUrlParse(apiKeyForLimits.trim());
      }

      return {'title': title.trim(), 'content': content.trim()};
    } catch (e) {
      if (e is SubscriptionParsingLimitException) rethrow;
      // Re-throw as a more descriptive error
      throw Exception('Failed to parse URL: $e');
    }
  }

  /// Validates URL and blocks SSRF targets (localhost, private networks, metadata).
  bool _isValidUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.isAbsolute) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;

    final host = uri.host.toLowerCase();
    if (host.isEmpty) return false;

    if (host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host == '::1') {
      return false;
    }

    if (host.startsWith('10.')) return false;
    if (host.startsWith('192.168.')) return false;
    if (host.startsWith('172.16.') ||
        host.startsWith('172.17.') ||
        host.startsWith('172.18.') ||
        host.startsWith('172.19.') ||
        host.startsWith('172.2') ||
        host.startsWith('172.30.') ||
        host.startsWith('172.31.')) {
      return false;
    }

    if (host == '169.254.169.254') return false;

    return true;
  }

  /// Extracts title from h1 or title tag
  String? _extractTitle(Document document) {
    // Try h1 first
    final h1Element = document.querySelector('h1');
    if (h1Element != null && h1Element.text.trim().isNotEmpty) {
      return h1Element.text.trim();
    }

    // Fall back to title tag
    final titleElement = document.querySelector('title');
    if (titleElement != null && titleElement.text.trim().isNotEmpty) {
      return titleElement.text.trim();
    }

    return null;
  }

  /// Extracts and filters content from paragraph tags
  String _extractContent(Document document) {
    final paragraphs = document.querySelectorAll('p');
    final List<String> validParagraphs = [];

    // Common junk phrases to exclude
    final junkPatterns = [
      'privacy policy',
      'terms of service',
      'follow us',
      'subscribe',
      'newsletter',
      'cookie',
      '©',
      'copyright',
      'all rights reserved',
      'contact us',
      'about us',
      'advertisement',
      'ads',
      'share this',
      'leave a comment',
      'comments are closed',
      'sign up',
      'log in',
      'sign in',
      'menu',
      'navigation',
      'search',
    ];

    for (final element in paragraphs) {
      final text = element.text.trim();

      // Skip if too short
      if (text.length < 40) continue;

      // Skip if contains junk patterns
      final lowerText = text.toLowerCase();
      if (junkPatterns.any((pattern) => lowerText.contains(pattern))) {
        continue;
      }

      validParagraphs.add(text);
    }

    // Join paragraphs with double newline
    return validParagraphs.join('\n\n');
  }
}
