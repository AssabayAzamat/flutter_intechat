import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  // Ollama server endpoint
  static const String _ollamaBaseUrl = 'http://localhost:11434';
  static const String _defaultModel =
      'llama3.2'; // Using Llama 3.2 - faster and smarter!

  /// Send a message to Ollama and get a response
  Future<String> sendMessage(String message) async {
    try {
      final response = await http.post(
        Uri.parse('$_ollamaBaseUrl/api/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': _defaultModel,
          'prompt': message,
          'stream': false,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'No response from Ollama';
      } else {
        return 'Error: Unable to connect to Ollama (Status: ${response.statusCode})';
      }
    } catch (e) {
      return 'Error connecting to Ollama at $_ollamaBaseUrl: $e\n\n'
          'Make sure Ollama is running: `ollama serve`';
    }
  }

  /// Send a message to Ollama and get a streaming response
  Stream<String> sendMessageStream(String message) async* {
    try {
      final request = http.Request(
        'POST',
        Uri.parse('$_ollamaBaseUrl/api/generate'),
      );

      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode({
        'model': _defaultModel,
        'prompt': message,
        'stream': true,
      });

      final streamedResponse = await request.send();

      if (streamedResponse.statusCode == 200) {
        await for (var chunk in streamedResponse.stream.transform(
          utf8.decoder,
        )) {
          // Ollama sends newline-delimited JSON
          final lines = chunk
              .split('\n')
              .where((line) => line.trim().isNotEmpty);

          for (var line in lines) {
            try {
              final data = jsonDecode(line);
              if (data['response'] != null) {
                yield data['response'];
              }

              // Check if generation is done
              if (data['done'] == true) {
                return;
              }
            } catch (e) {
              // Skip malformed JSON lines
              continue;
            }
          }
        }
      } else {
        yield 'Error: Unable to connect to Ollama (Status: ${streamedResponse.statusCode})';
      }
    } catch (e) {
      yield 'Error connecting to Ollama at $_ollamaBaseUrl: $e\n\n'
          'Make sure Ollama is running: `ollama serve`';
    }
  }

  /// Generate conferences using Ollama
  Future<String> getGeneratedConferences() async {
    try {
      final prompt = '''
        Generate a strictly valid JSON list of 5 realistic IT conferences for the next 3 months (starting now).
        Each object must have these fields:
        - title (string)
        - description (string)
        - startTime (ISO 8601 string)
        - endTime (ISO 8601 string)
        - location (string)
        - speaker (string)
        - imageUrl (use a placeholder URL like https://placehold.co/600x400)
        - category (one of: Mobile, AI, Web, Cloud, DevOps)
        
        Do not use markdown formatting. Return purely the array JSON.
        ''';

      final response = await http.post(
        Uri.parse('$_ollamaBaseUrl/api/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': _defaultModel,
          'prompt': prompt,
          'stream': false,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['response'] ?? '[]';
        return text.replaceAll('```json', '').replaceAll('```', '').trim();
      } else {
        return '[]';
      }
    } catch (e) {
      return '[]';
    }
  }

  /// Get list of available models
  Future<List<String>> getAvailableModels() async {
    try {
      final response = await http.get(Uri.parse('$_ollamaBaseUrl/api/tags'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final models =
            (data['models'] as List?)
                ?.map((m) => m['name'] as String)
                .toList() ??
            [];
        return models;
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  /// Check if Ollama server is running
  Future<bool> isOllamaRunning() async {
    try {
      final response = await http
          .get(Uri.parse(_ollamaBaseUrl))
          .timeout(const Duration(seconds: 2));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get Ollama version
  Future<String> getOllamaVersion() async {
    try {
      final response = await http.get(Uri.parse('$_ollamaBaseUrl/api/version'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['version'] ?? 'unknown';
      } else {
        return 'unknown';
      }
    } catch (e) {
      return 'error';
    }
  }
}
