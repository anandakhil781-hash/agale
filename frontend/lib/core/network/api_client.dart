import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../errors/app_exception.dart';
import '../errors/error_mapper.dart';
import 'dio_client.dart';

/// Thin typed wrapper around [Dio] that standardizes JSON parsing and error mapping.
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) parser,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return parser(response.data);
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) parser,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return parser(response.data);
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});
