import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../errors/error_mapper.dart';
import '../utils/app_logger.dart';

/// Holds the active short-lived JWT access token purely in memory (never localStorage).
final inMemoryAccessTokenProvider = StateProvider<String?>((ref) => null);

class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._ref);

  final Ref _ref;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _ref.read(inMemoryAccessTokenProvider);
    final isAuthPublic =
        options.path.endsWith('/auth/login') || options.path.endsWith('/auth/refresh');
    if (token != null && token.isNotEmpty && !isAuthPublic) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

/// Interceptor that logs outbound requests and inbound responses in non-prod environments.
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor(this._logger);

  final AppLogger _logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _logger.info('HTTP ${options.method} ${options.uri}', name: 'Dio');
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _logger.info(
      'HTTP ${response.statusCode} ${response.requestOptions.uri}',
      name: 'Dio',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _logger.warning(
      'HTTP Error ${err.response?.statusCode ?? err.type} ${err.requestOptions.uri}',
      name: 'Dio',
      error: err,
    );
    handler.next(err);
  }
}

/// Interceptor that enriches Dio errors with mapped [AppException] instances.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final mapped = ErrorMapper.map(err);
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
        message: mapped.message,
      ),
    );
  }
}

/// Shared Dio instance provider configured via [AppConfig], auth header injection, and logging.
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final logger = ref.watch(appLoggerProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      headers: const <String, dynamic>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll(<Interceptor>[
    AuthTokenInterceptor(ref),
    LoggingInterceptor(logger),
    ErrorInterceptor(),
  ]);

  return dio;
});
