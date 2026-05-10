import 'package:flutter/foundation.dart';

enum LogLevel { info, error }

class AsyncLogger {
  AsyncLogger._();
  static final AsyncLogger instance = AsyncLogger._();

  void log(String message, {LogLevel level = LogLevel.info}) {
    // Non-blocking log using Future to ensure it doesn't impact UI performance during heavy tasks
    Future.microtask(() {
      final prefix = level == LogLevel.error ? '[ERROR]' : '[INFO]';
      debugPrint('$prefix ${DateTime.now().toIso8601String()}: $message');
    });
  }
}
