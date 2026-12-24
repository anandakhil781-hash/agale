import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../models/auth_models.dart';

abstract class AuthService {
  Future<AuthSession> login({required String email, required String password});
  Future<AuthSession> refresh();
  Future<void> logout();
}

class HttpAuthService implements AuthService {
  const HttpAuthService(this._dio);

  final Dio _dio;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/login',
        data: <String, dynamic>{
          'email': email.trim(),
          'password': password,
        },
        options: Options(extra: const <String, dynamic>{'withCredentials': true}),
      );
      return _parseSession(response.data);
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  @override
  Future<AuthSession> refresh() async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/refresh',
        options: Options(extra: const <String, dynamic>{'withCredentials': true}),
      );
      return _parseSession(response.data);
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post<dynamic>(
        '/auth/logout',
        options: Options(extra: const <String, dynamic>{'withCredentials': true}),
      );
    } catch (_) {
      // Clear local session regardless of network response
    }
  }

  static AuthSession _parseSession(dynamic json) {
    if (json is Map<String, dynamic> && json['data'] is Map<String, dynamic>) {
      final data = json['data'] as Map<String, dynamic>;
      return AuthSession(
        accessToken: data['accessToken'] as String? ?? '',
        user: AuthUser.fromJson(
          data['user'] as Map<String, dynamic>? ?? const <String, dynamic>{},
        ),
      );
    }
    throw const FormatException('Invalid auth response payload');
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return HttpAuthService(ref.watch(dioProvider));
});
