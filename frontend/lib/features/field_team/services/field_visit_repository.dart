import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../../admin/models/admin_models.dart';
import '../../booking/models/booking_models.dart';
import '../models/field_visit_models.dart';

abstract class FieldVisitRepository {
  Future<FieldDashboardData> getDashboard();
  Future<AdminAppointment> getAppointment(String appointmentId);
  Future<SiteVisitRecord?> findVisitByAppointment(String appointmentId);
  Future<SiteVisitRecord> startVisit(String appointmentId);
  Future<SiteVisitRecord> updateVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  });
  Future<SiteVisitRecord> uploadSitePhotos(
    String visitId,
    List<RoomPhotoDraft> photos,
  );
  Future<SiteVisitRecord> submitVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  });

  Future<List<RoomMeasurementRecord>> listMeasurements(String visitId);
  Future<RoomMeasurementRecord> createMeasurement({
    required String siteVisitId,
    required String roomName,
    required String windowLabel,
    required String productRequirement,
    required double widthValue,
    required double heightValue,
    required String unit,
    required String mountType,
    bool motorized = false,
    String? notes,
  });
  Future<void> deleteMeasurement(String id);

  Future<List<FabricSelectionRecord>> listFabricSelections(String visitId);
  Future<FabricSelectionRecord> createFabricSelection({
    required String siteVisitId,
    String? measurementId,
    required String roomName,
    required String fabricName,
    String? colourPreference,
    String? finishPreference,
    String liningType = 'NONE',
    String? trackOrRodType,
    String? pleatStyle,
    String? notes,
  });
  Future<void> deleteFabricSelection(String id);
}

class HttpFieldVisitRepository implements FieldVisitRepository {
  const HttpFieldVisitRepository(this._dio);

  final Dio _dio;

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (err) {
      final inner = err.error;
      if (inner is AppException) throw inner;
      throw ErrorMapper.map(err);
    } catch (err) {
      throw ErrorMapper.map(err);
    }
  }

  @override
  Future<FieldDashboardData> getDashboard() => _guard(() async {
        final res = await _dio.get<dynamic>('/site-visits/dashboard');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return FieldDashboardData.fromJson(data);
      });

  @override
  Future<AdminAppointment> getAppointment(String appointmentId) => _guard(() async {
        final res = await _dio.get<dynamic>('/appointments/$appointmentId');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminAppointment.fromJson(data);
      });

  @override
  Future<SiteVisitRecord?> findVisitByAppointment(String appointmentId) =>
      _guard(() async {
        final res =
            await _dio.get<dynamic>('/site-visits/by-appointment/$appointmentId');
        final data = (res.data as Map<String, dynamic>)['data'];
        if (data is Map<String, dynamic>) {
          return SiteVisitRecord.fromJson(data);
        }
        return null;
      });

  @override
  Future<SiteVisitRecord> startVisit(String appointmentId) => _guard(() async {
        final res = await _dio.post<dynamic>(
          '/site-visits',
          data: <String, dynamic>{
            'appointmentId': appointmentId,
            'markArrived': true,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return SiteVisitRecord.fromJson(data);
      });

  @override
  Future<SiteVisitRecord> updateVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/site-visits/$visitId',
          data: <String, dynamic>{
            'customerPreferences': ?customerPreferences,
            'budgetExpectation': ?budgetExpectation,
            'summaryNotes': ?summaryNotes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return SiteVisitRecord.fromJson(data);
      });

  @override
  Future<SiteVisitRecord> uploadSitePhotos(
    String visitId,
    List<RoomPhotoDraft> photos,
  ) =>
      _guard(() async {
        final formData = FormData();
        for (final p in photos) {
          formData.files.add(
            MapEntry<String, MultipartFile>(
              'photos',
              MultipartFile.fromBytes(
                p.bytes,
                filename: p.name,
                contentType: DioMediaType.parse(p.mimeType),
              ),
            ),
          );
        }
        final res = await _dio.post<dynamic>(
          '/site-visits/$visitId/photos',
          data: formData,
          options: Options(contentType: 'multipart/form-data'),
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return SiteVisitRecord.fromJson(data);
      });

  @override
  Future<SiteVisitRecord> submitVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/site-visits/$visitId/submit',
          data: <String, dynamic>{
            'customerPreferences': ?customerPreferences,
            'budgetExpectation': ?budgetExpectation,
            'summaryNotes': ?summaryNotes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return SiteVisitRecord.fromJson(data);
      });

  @override
  Future<List<RoomMeasurementRecord>> listMeasurements(String visitId) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/measurements',
          queryParameters: <String, dynamic>{'siteVisitId': visitId, 'limit': 100},
        );
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(RoomMeasurementRecord.fromJson)
            .toList();
      });

  @override
  Future<RoomMeasurementRecord> createMeasurement({
    required String siteVisitId,
    required String roomName,
    required String windowLabel,
    required String productRequirement,
    required double widthValue,
    required double heightValue,
    required String unit,
    required String mountType,
    bool motorized = false,
    String? notes,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/measurements',
          data: <String, dynamic>{
            'siteVisitId': siteVisitId,
            'roomName': roomName,
            'windowLabel': windowLabel,
            'productRequirement': productRequirement,
            'widthValue': widthValue,
            'heightValue': heightValue,
            'unit': unit,
            'mountType': mountType,
            'motorized': motorized,
            'notes': ?notes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return RoomMeasurementRecord.fromJson(data);
      });

  @override
  Future<void> deleteMeasurement(String id) => _guard(() async {
        await _dio.delete<dynamic>('/measurements/$id');
      });

  @override
  Future<List<FabricSelectionRecord>> listFabricSelections(String visitId) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/fabric-selections',
          queryParameters: <String, dynamic>{'siteVisitId': visitId, 'limit': 100},
        );
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(FabricSelectionRecord.fromJson)
            .toList();
      });

  @override
  Future<FabricSelectionRecord> createFabricSelection({
    required String siteVisitId,
    String? measurementId,
    required String roomName,
    required String fabricName,
    String? colourPreference,
    String? finishPreference,
    String liningType = 'NONE',
    String? trackOrRodType,
    String? pleatStyle,
    String? notes,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/fabric-selections',
          data: <String, dynamic>{
            'siteVisitId': siteVisitId,
            'measurementId': ?measurementId,
            'roomName': roomName,
            'fabricName': fabricName,
            'colourPreference': ?colourPreference,
            'finishPreference': ?finishPreference,
            'liningType': liningType,
            'trackOrRodType': ?trackOrRodType,
            'pleatStyle': ?pleatStyle,
            'notes': ?notes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return FabricSelectionRecord.fromJson(data);
      });

  @override
  Future<void> deleteFabricSelection(String id) => _guard(() async {
        await _dio.delete<dynamic>('/fabric-selections/$id');
      });
}

final fieldVisitRepositoryProvider = Provider<FieldVisitRepository>((ref) {
  return HttpFieldVisitRepository(ref.watch(dioProvider));
});
