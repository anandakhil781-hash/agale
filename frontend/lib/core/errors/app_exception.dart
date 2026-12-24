/// Base typed exception hierarchy for frontend error handling.
sealed class AppException implements Exception {
  const AppException(
    this.message, {
    this.code = 'APP_ERROR',
    this.statusCode,
    this.cause,
  });

  final String message;
  final String code;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => '$runtimeType(code: $code, status: $statusCode, message: $message)';
}

final class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Unable to connect. Please check your internet connection.',
    Object? cause,
  ]) : super(code: 'NETWORK_ERROR', cause: cause);
}

final class TimeoutException extends AppException {
  const TimeoutException([
    super.message = 'The request timed out. Please try again.',
    Object? cause,
  ]) : super(code: 'TIMEOUT_ERROR', cause: cause);
}

final class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    this.fieldErrors = const <String, List<String>>{},
    super.cause,
  }) : super(code: 'VALIDATION_ERROR', statusCode: 400);

  final Map<String, List<String>> fieldErrors;
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Your session has expired. Please sign in again.',
    Object? cause,
  ]) : super(code: 'UNAUTHORIZED', statusCode: 401, cause: cause);
}

final class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'You do not have permission to perform this action.',
    Object? cause,
  ]) : super(code: 'FORBIDDEN', statusCode: 403, cause: cause);
}

final class NotFoundException extends AppException {
  const NotFoundException([
    super.message = 'The requested resource could not be found.',
    Object? cause,
  ]) : super(code: 'NOT_FOUND', statusCode: 404, cause: cause);
}

final class ServerException extends AppException {
  const ServerException([
    super.message = 'Something went wrong on our server. Please try again later.',
    int? statusCode,
    Object? cause,
  ]) : super(code: 'SERVER_ERROR', statusCode: statusCode, cause: cause);
}

final class UnknownAppException extends AppException {
  const UnknownAppException([
    super.message = 'An unexpected error occurred.',
    Object? cause,
  ]) : super(code: 'UNKNOWN_ERROR', cause: cause);
}
