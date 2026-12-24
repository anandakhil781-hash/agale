import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/core/errors/app_exception.dart';
import 'package:nikkoo_curtains/core/errors/error_mapper.dart';

void main() {
  group('ErrorMapper', () {
    final reqOptions = RequestOptions(path: '/health');

    test('maps timeout and connection errors', () {
      final timeoutErr = DioException(
        requestOptions: reqOptions,
        type: DioExceptionType.connectionTimeout,
      );
      final netErr = DioException(
        requestOptions: reqOptions,
        type: DioExceptionType.connectionError,
      );

      expect(ErrorMapper.map(timeoutErr), isA<TimeoutException>());
      expect(ErrorMapper.map(netErr), isA<NetworkException>());
    });

    test('maps HTTP status codes with backend error payload', () {
      DioException badResponse(int statusCode, String message) {
        return DioException(
          requestOptions: reqOptions,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: reqOptions,
            statusCode: statusCode,
            data: <String, dynamic>{
              'error': <String, dynamic>{
                'code': 'ERR_$statusCode',
                'message': message,
              },
            },
          ),
        );
      }

      final v = ErrorMapper.map(badResponse(400, 'Invalid input'));
      expect(v, isA<ValidationException>());
      expect(v.message, 'Invalid input');

      expect(ErrorMapper.map(badResponse(401, 'Auth required')), isA<UnauthorizedException>());
      expect(ErrorMapper.map(badResponse(403, 'Denied')), isA<ForbiddenException>());
      expect(ErrorMapper.map(badResponse(404, 'Missing')), isA<NotFoundException>());
      expect(ErrorMapper.map(badResponse(503, 'Down')), isA<ServerException>());
    });
  });
}
