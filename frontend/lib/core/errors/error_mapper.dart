import 'package:dio/dio.dart';
import 'app_exception.dart';

/// Maps network, HTTP, and unexpected exceptions into typed [AppException]s.
abstract final class ErrorMapper {
  static AppException map(Object error) {
    if (error is AppException) return error;

    if (error is DioException) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.transformTimeout =>
          TimeoutException(
            'The server took too long to respond. Please try again.',
            error,
          ),
        DioExceptionType.connectionError => NetworkException(
            'Could not reach the server. Check your connection and try again.',
            error,
          ),
        DioExceptionType.badResponse => _mapBadResponse(error),
        DioExceptionType.cancel => const UnknownAppException('Request was cancelled.'),
        DioExceptionType.badCertificate => const NetworkException(
            'Secure connection could not be verified.',
          ),
        DioExceptionType.unknown => NetworkException(
            'A network error occurred while communicating with the server.',
            error,
          ),
      };
    }

    return UnknownAppException('An unexpected error occurred.', error);
  }

  static AppException _mapBadResponse(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    String? serverMessage;
    String? serverCode;

    if (body is Map<String, dynamic>) {
      final errObj = body['error'];
      if (errObj is Map<String, dynamic>) {
        serverMessage = errObj['message'] as String?;
        serverCode = errObj['code'] as String?;
      }
    }

    return switch (status) {
      400 || 422 => ValidationException(
          serverMessage ?? 'Please review the submitted details.',
          cause: error,
        ),
      401 => UnauthorizedException(
          serverMessage ?? 'Authentication required.',
          error,
        ),
      403 => ForbiddenException(
          serverMessage ?? 'You do not have access to this resource.',
          error,
        ),
      404 => NotFoundException(
          serverMessage ?? 'Requested item was not found.',
          error,
        ),
      _ when status != null && status >= 500 => ServerException(
          serverMessage ?? 'Server error ($status). Please try again shortly.',
          status,
          error,
        ),
      _ => UnknownAppException(
          serverMessage ?? 'Request failed${serverCode != null ? ' ($serverCode)' : ''}.',
          error,
        ),
    };
  }
}
