import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/logger/async_logger.dart';

enum MessageRole { user, assistant }

class Message {
  String text;
  final MessageRole role;
  final String? mediaPath;
  final DateTime timestamp;

  Message({
    required this.text,
    required this.role,
    this.mediaPath,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'role': role == MessageRole.user ? 'user' : 'assistant',
      'content': text,
    };
  }
}

class ChatState extends ChangeNotifier {
  final List<Message> _messages = [];
  bool _isTyping = false;
  String? _pendingMediaPath;
  ApiClient? _activeClient;

  List<Message> get messages => List.unmodifiable(_messages);
  bool get isTyping => _isTyping;
  String? get pendingMediaPath => _pendingMediaPath;

  void addMessage(Message message) {
    _messages.add(message);
    notifyListeners();
  }

  void setPendingMedia(String? path) {
    _pendingMediaPath = path;
    notifyListeners();
  }

  void stopGeneration() {
    if (_isTyping) {
      _isTyping = false;
      _activeClient?.dispose();
      _activeClient = null;
      AsyncLogger.instance.log('Generation interrupted by user.');
      notifyListeners();
    }
  }

  void _updateLastAssistantMessage(String chunk) {
    if (_messages.isNotEmpty && _messages.last.role == MessageRole.assistant) {
      _messages.last.text += chunk;
      notifyListeners();
    }
  }

  Future<void> sendMessage(String text, {
    required String endpoint,
    required String model,
    String? apiKey,
    String? mediaPath,
    bool stream = true,
  }) async {
    final effectiveMediaPath = mediaPath ?? _pendingMediaPath;
    if (text.isEmpty && effectiveMediaPath == null) return;

    final userMessage = Message(text: text, role: MessageRole.user, mediaPath: effectiveMediaPath);
    addMessage(userMessage);
    
    _pendingMediaPath = null;
    _isTyping = true;
    _activeClient = ApiClient(baseUrl: endpoint, apiKey: apiKey);
    notifyListeners();

    try {
      final jsonMessages = await Future.wait(_messages.map((m) async {
        if (m.mediaPath != null && m.role == MessageRole.user) {
          try {
            final file = File(m.mediaPath!);
            if (await file.exists()) {
              final bytes = await file.readAsBytes();
              final base64Image = base64Encode(bytes);
              String mimeType = 'image/jpeg';
              final pathLower = m.mediaPath!.toLowerCase();
              if (pathLower.endsWith('.png')) mimeType = 'image/png';
              else if (pathLower.endsWith('.gif')) mimeType = 'image/gif';
              else if (pathLower.endsWith('.webp')) mimeType = 'image/webp';
              
              AsyncLogger.instance.log('Attaching image to message: ${m.mediaPath}');
              return {
                'role': 'user',
                'content': [
                  if (m.text.isNotEmpty) {'type': 'text', 'text': m.text},
                  {
                    'type': 'image_url',
                    'image_url': {
                      'url': 'data:$mimeType;base64,$base64Image'
                    }
                  }
                ],
              };
            }
          } catch (e) {
            AsyncLogger.instance.log('Error encoding image: $e', level: LogLevel.error);
          }
        }
        return m.toJson();
      }));

      final payload = {
        'model': model,
        'messages': jsonMessages,
      };

      final client = _activeClient;
      if (client == null) return;

      if (stream) {
        final assistantMessage = Message(text: '', role: MessageRole.assistant);
        addMessage(assistantMessage);

        await for (final chunk in client.streamPost('/v1/chat/completions', payload)) {
          if (!_isTyping) {
            AsyncLogger.instance.log('Stream loop breaking due to user interruption.');
            break;
          }
          try {
            final decoded = jsonDecode(chunk);
            final content = decoded['choices']?[0]?['delta']?['content'] ?? '';
            _updateLastAssistantMessage(content);
          } catch (e) {
            _updateLastAssistantMessage(chunk);
          }
        }
        AsyncLogger.instance.log('Finished or interrupted stream message.');
      } else {
        final response = await client.post('/v1/chat/completions', payload);
        if (!_isTyping) return;
        final assistantText = response['choices']?[0]?['message']?['content'] ?? 'No response content';
        addMessage(Message(text: assistantText, role: MessageRole.assistant));
        AsyncLogger.instance.log('Received full message from model.');
      }
    } catch (e) {
      if (!_isTyping) return;
      AsyncLogger.instance.log('Failed to send message: $e', level: LogLevel.error);
      addMessage(Message(
        text: 'Error: Could not reach the model. Please check your endpoint configuration.', 
        role: MessageRole.assistant
      ));
    } finally {
      _isTyping = false;
      _activeClient?.dispose();
      _activeClient = null;
      notifyListeners();
    }
  }
}
