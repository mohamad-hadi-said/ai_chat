import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../config/config_screen.dart';
import '../config/config_state.dart';
import 'chat_state.dart';
import 'widgets/attachment_menu.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSend() {
    final chatState = context.read<ChatState>();
    final configState = context.read<ConfigState>();
    final text = _controller.text.trim();
    
    if (text.isNotEmpty || chatState.pendingMediaPath != null) {
      chatState.sendMessage(
        text,
        endpoint: configState.endpoint,
        model: configState.selectedModel ?? '',
        apiKey: configState.apiKey,
      );
      _controller.clear();
      _scrollToBottom();
    }
  }

  bool _isImage(String path) {
    final ext = path.toLowerCase();
    return ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.png') ||
        ext.endsWith('.gif') ||
        ext.endsWith('.webp') ||
        ext.endsWith('.bmp');
  }

  Widget _buildFilePreview(String path, {double? height, BoxFit? fit}) {
    final fileName = path.split('/').last;
    if (_isImage(path)) {
      return Image.file(
        File(path),
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildGenericFileIcon(fileName),
      );
    } else {
      return _buildGenericFileIcon(fileName);
    }
  }

  Widget _buildGenericFileIcon(String fileName) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.attachment, color: Colors.white70),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            fileName,
            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.white70),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = context.watch<ChatState>();
    final configState = context.watch<ConfigState>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('AI Chat', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Configuration',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const ConfigScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              itemCount: chatState.messages.length,
              itemBuilder: (context, index) {
                final message = chatState.messages[index];
                final isUser = message.role == MessageRole.user;
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: isUser ? Colors.deepPurple : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: isUser ? const Radius.circular(20) : const Radius.circular(4),
                          bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(20),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.mediaPath != null)
                            Padding(
                              padding: EdgeInsets.only(bottom: message.text.isNotEmpty ? 12.0 : 0.0),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12.0),
                                child: _buildFilePreview(message.mediaPath!),
                              ),
                            ),
                          if (message.text.isNotEmpty) 
                            isUser
                                ? Text(
                                    message.text,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      height: 1.4,
                                    ),
                                  )
                                : MarkdownBody(
                                    data: message.text,
                                    styleSheet: MarkdownStyleSheet(
                                      p: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 15,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (chatState.isTyping)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 50,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              ),
            ),
          
          // Model Selector & Input Area
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Model Selector
                  if (configState.availableModels.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, size: 18, color: Colors.deepPurple),
                          const SizedBox(width: 8),
                          const Text('Model:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: configState.selectedModel,
                                isDense: true,
                                icon: const Icon(Icons.arrow_drop_down, size: 20),
                                style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500),
                                items: configState.availableModels.map((model) {
                                  return DropdownMenuItem(
                                    value: model,
                                    child: Text(model, overflow: TextOverflow.ellipsis),
                                  );
                                }).toList(),
                                onChanged: (value) => configState.setSelectedModel(value),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  // Pending Media Preview
                  if (chatState.pendingMediaPath != null)
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8.0),
                            child: _buildFilePreview(
                              chatState.pendingMediaPath!,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => chatState.setPendingMedia(null),
                              child: Container(
                                padding: const EdgeInsets.all(4.0),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  // Text Input
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.add_circle_rounded, size: 28),
                          color: Colors.grey[600],
                          tooltip: 'Attach Media',
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (_) => AttachmentMenu(
                                onMediaSelected: (path) {
                                  chatState.setPendingMedia(path);
                                  _scrollToBottom();
                                },
                              ),
                            );
                          },
                        ),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: TextField(
                              controller: _controller,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              decoration: const InputDecoration(
                                hintText: 'Message AI...',
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                              onSubmitted: (_) => _handleSend(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2.0),
                          child: CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            radius: 22,
                            child: IconButton(
                              icon: Icon(
                                chatState.isTyping 
                                  ? Icons.stop_rounded 
                                  : Icons.arrow_upward_rounded, 
                                size: chatState.isTyping ? 24 : 20,
                              ),
                              color: Colors.white,
                              onPressed: chatState.isTyping 
                                ? chatState.stopGeneration 
                                : _handleSend,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
