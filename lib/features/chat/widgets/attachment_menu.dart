import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/logger/async_logger.dart';

class AttachmentMenu extends StatefulWidget {
  final Function(String path) onMediaSelected;

  const AttachmentMenu({super.key, required this.onMediaSelected});

  @override
  State<AttachmentMenu> createState() => _AttachmentMenuState();
}

class _AttachmentMenuState extends State<AttachmentMenu> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(source: source);
      if (image != null && mounted) {
        AsyncLogger.instance.log('Image selected: ${image.path}');
        widget.onMediaSelected(image.path);
        Navigator.pop(context);
      }
    } catch (e) {
      AsyncLogger.instance.log('Error picking image: $e', level: LogLevel.error);
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      try {
        final path = await _recorder.stop();
        setState(() => _isRecording = false);
        if (path != null && mounted) {
          AsyncLogger.instance.log('Voice recording saved: $path');
          widget.onMediaSelected(path);
          Navigator.pop(context);
        }
      } catch (e) {
        AsyncLogger.instance.log('Error stopping recorder: $e', level: LogLevel.error);
      }
    } else {
      try {
        if (await _recorder.hasPermission()) {
          final directory = await getTemporaryDirectory();
          final path = '${directory.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
          
          await _recorder.start(const RecordConfig(), path: path);
          setState(() => _isRecording = true);
          AsyncLogger.instance.log('Recording started at $path');
        } else {
          AsyncLogger.instance.log('Microphone permission denied', level: LogLevel.error);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Microphone permission is required.')),
            );
          }
        }
      } catch (e) {
        AsyncLogger.instance.log('Error starting recorder: $e', level: LogLevel.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_isRecording) ...[
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.deepPurple),
              title: const Text('Take Photo'),
              onTap: () => _pickImage(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.deepPurple),
              title: const Text('Choose from Gallery'),
              onTap: () => _pickImage(ImageSource.gallery),
            ),
            const Divider(),
          ],
          ListTile(
            leading: Icon(
              _isRecording ? Icons.stop : Icons.mic,
              color: _isRecording ? Colors.red : Colors.deepPurple,
            ),
            title: Text(_isRecording ? 'Stop Recording' : 'Record Voice'),
            onTap: _toggleRecording,
          ),
          if (_isRecording)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                  ),
                  SizedBox(width: 12),
                  Text('Recording...', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
