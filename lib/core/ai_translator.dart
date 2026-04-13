import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:customer_app/core/strings.dart';

class AiTranslator {
  final String apiKey;
  final String baseUrl;
  final String model;
  final String providerLabel;
  final http.Client _client;

  AiTranslator({
    required this.apiKey,
    required this.baseUrl,
    required this.model,
    this.providerLabel = 'AI',
    http.Client? client,
  })
      : _client = client ?? http.Client();

  bool get hasKey => apiKey.isNotEmpty;

  Future<String?> translate(String text, {required AppLanguage target}) async {
    if (apiKey.isEmpty) {
      _log('Missing $providerLabel API key.');
      return null;
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final targetLabel = target == AppLanguage.hi ? 'Hindi' : 'English';
    final normalizedBaseUrl =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$normalizedBaseUrl/chat/completions');

    final payload = {
      'model': model,
      'temperature': 0.2,
      'max_tokens': 200,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a translator. Return only the translated text, no extra words.',
        },
        {
          'role': 'user',
          'content':
              'Translate the following text to $targetLabel:\n\n$trimmed',
        },
      ],
    };

    http.Response response;
    try {
      response = await _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode(payload),
      );
    } catch (e) {
      _log('Network error: $e');
      return null;
    }

    if (response.statusCode != 200) {
      _log('HTTP ${response.statusCode}: ${response.body}');
      return null;
    }

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (e) {
      _log('JSON error: $e');
      return null;
    }

    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      _log('No choices in response.');
      return null;
    }
    final message = choices.first['message'];
    if (message is! Map) {
      _log('Missing message in response.');
      return null;
    }
    final content = message['content'];
    if (content is! String) {
      _log('Missing content in response.');
      return null;
    }
    return content.trim();
  }

  void _log(String message) {
    // ignore: avoid_print
    print('${providerLabel}Translate: $message');
  }
}
