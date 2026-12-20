import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Talks to the `/api/chat` serverless function. The model API key lives only
/// on the server.
class AiService {
  static const _site = 'https://intechat-web.vercel.app';
  static const _override = String.fromEnvironment('AI_ENDPOINT');

  static Uri get _endpoint {
    if (_override.isNotEmpty) return Uri.parse(_override);
    return kIsWeb
        ? Uri.base.resolve('/api/chat')
        : Uri.parse('$_site/api/chat');
  }

  static Future<bool>? _configured;

  /// Whether the server has a model key; the AI entry points hide otherwise.
  static Future<bool> isConfigured() => _configured ??= _probe();

  static Future<bool> _probe() async {
    try {
      final response = await http
          .get(_endpoint)
          .timeout(const Duration(seconds: 5));
      return jsonDecode(response.body)['configured'] == true;
    } catch (_) {
      _configured = null; // Ask again next time.
      return false;
    }
  }

  /// [history] holds `{sender: 'user'|'ai', text}` entries, newest last.
  Future<String> send(List<Map<String, String>> history) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final response = await http
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'messages': history}),
        )
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw Exception('The advisor is unavailable (${response.statusCode})');
    }
    return jsonDecode(utf8.decode(response.bodyBytes))['reply'] as String;
  }
}
