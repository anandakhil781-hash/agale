import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../models/booking_models.dart';

/// Contract for submitting consultation bookings, uploading room photos, and checking references.
abstract class BookingService {
  Future<List<String>> uploadRoomPhotos(List<RoomPhotoDraft> photos);
  Future<BookingConfirmation> submitBooking(
    BookingRequestPayload payload, {
    required String idempotencyKey,
  });
  Future<BookingConfirmation> lookupByReference(String reference);
}

class HttpBookingService implements BookingService {
  HttpBookingService(this._dio, String apiBaseUrl)
      : _bookingsBaseUrl = Uri.parse(apiBaseUrl).resolve('/api/bookings').toString();

  final Dio _dio;
  final String _bookingsBaseUrl;

  @override
  Future<List<String>> uploadRoomPhotos(List<RoomPhotoDraft> photos) async {
    if (photos.isEmpty) return const <String>[];

    try {
      final formData = FormData();
      for (final photo in photos) {
        formData.files.add(
          MapEntry<String, MultipartFile>(
            'photos',
            MultipartFile.fromBytes(
              photo.bytes,
              filename: photo.name,
              contentType: DioMediaType.parse(photo.mimeType),
            ),
          ),
        );
      }

      final response = await _dio.post<dynamic>(
        '$_bookingsBaseUrl/uploads',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final body = response.data;
      if (body is Map<String, dynamic> && body['data'] is List<dynamic>) {
        return (body['data'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map((e) => e['uploadToken'] as String? ?? '')
            .where((t) => t.isNotEmpty)
            .toList();
      }
      throw const FormatException('Unexpected upload response format');
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  @override
  Future<BookingConfirmation> submitBooking(
    BookingRequestPayload payload, {
    required String idempotencyKey,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        _bookingsBaseUrl,
        data: payload.toJson(),
        options: Options(
          headers: <String, dynamic>{
            'Idempotency-Key': idempotencyKey,
          },
        ),
      );

      final body = response.data;
      if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
        return BookingConfirmation.fromJson(body['data'] as Map<String, dynamic>);
      }
      throw const FormatException('Unexpected booking response format');
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  @override
  Future<BookingConfirmation> lookupByReference(String reference) async {
    try {
      final normalized = reference.trim().toUpperCase();
      final response = await _dio.get<dynamic>(
        '$_bookingsBaseUrl/reference/$normalized',
      );
      final body = response.data;
      if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
        return BookingConfirmation.fromJson(body['data'] as Map<String, dynamic>);
      }
      throw const FormatException('Unexpected booking lookup response');
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }
}

final bookingServiceProvider = Provider<BookingService>((ref) {
  final dio = ref.watch(dioProvider);
  final config = ref.watch(appConfigProvider);
  return HttpBookingService(dio, config.apiBaseUrl);
});
