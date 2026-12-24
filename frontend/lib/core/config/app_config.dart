import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supported deployment environments for the Flutter application.
enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment fromString(String value) {
    return switch (value.toLowerCase().trim()) {
      'staging' => AppEnvironment.staging,
      'production' || 'prod' => AppEnvironment.production,
      _ => AppEnvironment.development,
    };
  }
}

/// Environment-specific runtime settings sourced from `--dart-define` values.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.enableLogging,
    this.useRemoteCatalog = false,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 15),
  });

  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'development');
    const rawApiBaseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://localhost:4000/api/v1',
    );
    const rawLogging = bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);
    const rawRemoteCatalog = bool.fromEnvironment('USE_REMOTE_CATALOG', defaultValue: false);

    final environment = AppEnvironment.fromString(rawEnv);
    final resolvedApiBaseUrl =
        kIsWeb && rawApiBaseUrl.startsWith('/')
            ? Uri.base.resolve(rawApiBaseUrl).toString()
            : rawApiBaseUrl;
    return AppConfig(
      environment: environment,
      apiBaseUrl: resolvedApiBaseUrl,
      enableLogging: environment != AppEnvironment.production && rawLogging,
      useRemoteCatalog: rawRemoteCatalog,
    );
  }

  final AppEnvironment environment;
  final String apiBaseUrl;
  final bool enableLogging;
  final bool useRemoteCatalog;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  bool get isDevelopment => environment == AppEnvironment.development;
  bool get isProduction => environment == AppEnvironment.production;
}

/// Application configuration DI provider.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
