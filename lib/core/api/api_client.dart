import 'dart:convert';
import 'package:http/http.dart' as http;
import '../logger/async_logger.dart';

class ApiClient {
  final String baseUrl;
  final String? apiKey;
  final http.Client _client = http.Client();

  ApiClient({required this.baseUrl, this.apiKey});

  Uri _buildUrl(String path) {
    String normalizedBase = baseUrl.endsWith('/') 
        ? baseUrl.substring(0, baseUrl.length - 1) 
        : baseUrl;
    String normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'ngrok-skip-browser-warning': 'true',
    if (apiKey != null && apiKey!.isNotEmpty) 'Authorization': 'Bearer $apiKey',
  };

  Future<dynamic> get(String path) async {
    final url = _buildUrl(path);
    AsyncLogger.instance.log('GET request to $url');
    
    try {
      final response = await _client.get(
        url,
        headers: _headers,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          return jsonDecode(response.body);
        } catch (_) {
          return response.body;
        }
      } else {
        AsyncLogger.instance.log('Request failed with status: ${response.statusCode}', level: LogLevel.error);
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      AsyncLogger.instance.log('API Client Error: $e', level: LogLevel.error);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final url = _buildUrl(path);
    AsyncLogger.instance.log('POST request to $url');
    
    try {
      final response = await _client.post(
        url,
        headers: _headers,
        body: jsonEncode(body),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        AsyncLogger.instance.log('Request failed with status: ${response.statusCode}', level: LogLevel.error);
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      AsyncLogger.instance.log('API Client Error: $e', level: LogLevel.error);
      rethrow;
    }
  }

  Stream<String> streamPost(String path, Map<String, dynamic> body) async* {
    final url = _buildUrl(path);
    AsyncLogger.instance.log('Streaming POST request to $url');

    final request = http.Request('POST', url);
    request.headers.addAll(_headers);
    request.body = jsonEncode({...body, 'stream': true});

    try {
      final response = await _client.send(request);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final stream = response.stream.transform(utf8.decoder).transform(const LineSplitter());
        await for (final line in stream) {
          if (line.trim().isEmpty) continue;
          if (line.startsWith('data: ')) {
            final data = line.substring(6).trim();
            if (data == '[DONE]') break;
            yield data;
          } else {
            yield line;
          }
        }
      } else {
        AsyncLogger.instance.log('Streaming request failed with status: ${response.statusCode}', level: LogLevel.error);
        throw Exception('Failed to load streaming data: ${response.statusCode}');
      }
    } catch (e) {
      AsyncLogger.instance.log('API Client Streaming Error: $e', level: LogLevel.error);
      rethrow;
    }
  }

  void dispose() {
    _client.close();
  }
}
