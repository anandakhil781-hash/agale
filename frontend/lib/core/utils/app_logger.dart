import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';

/// Structured application logger injected via Riverpod.
class AppLogger {
  const AppLogger({required this.enabled});

  final bool enabled;

  void info(String message, {String name = 'Nikkoo'}) {
    if (!enabled && !kDebugMode) return;
    developer.log(message, name: name, level: 800);
  }

  void warning(String message, {String name = 'Nikkoo', Object? error}) {
    if (!enabled && !kDebugMode) return;
    developer.log(message, name: name, level: 900, error: error);
  }

  void error(
    String message, {
    String name = 'Nikkoo',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

final appLoggerProvider = Provider<AppLogger>((ref) {
  final config = ref.watch(appConfigProvider);
  return AppLogger(enabled: config.enableLogging);
});
