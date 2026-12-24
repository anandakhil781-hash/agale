import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/network/dio_client.dart';
import '../../../field_team/models/field_visit_models.dart';
import '../../models/admin_models.dart';
import '../models/quotation_models.dart';

abstract class QuotationRepository {
  Future<PaginatedAdminList<QuotationModel>> listQuotations({
    int page = 1,
    int limit = 25,
    String? status,
    String? customerId,
    String? search,
  });
  Future<QuotationModel> getQuotation(String id);
  Future<List<QuotationModel>> listRevisions(String id);
  Future<QuotationModel> createQuotation({
    required String customerId,
    String? siteVisitId,
    required int installationChargeMinor,
    required int additionalChargeMinor,
    required int discountMinor,
    required double gstRatePercent,
    int validDays = 15,
    String? validUntil,
    String? termsAndConditions,
    String? notes,
    required List<QuotationLineInput> items,
  });
  Future<QuotationModel> updateDraftQuotation(
    String id, {
    String? siteVisitId,
    required int installationChargeMinor,
    required int additionalChargeMinor,
    required int discountMinor,
    required double gstRatePercent,
    String? validUntil,
    String? termsAndConditions,
    String? notes,
    required List<QuotationLineInput> items,
  });
  Future<QuotationModel> reviseQuotation(
    String id, {
    required String revisionReason,
  });
  Future<QuotationModel> updateStatus(String id, {required String status});
  Future<QuotationShareResult> shareQuotation(
    String id, {
    required String channel,
    String? recipient,
    String? message,
  });
  Future<Uint8List> downloadPdfBytes(String id);
  Future<AdminOrder> convertToOrder(String quotationId);

  Future<List<SiteVisitRecord>> listSiteVisits();
  Future<List<RoomMeasurementRecord>> listVisitMeasurements(String visitId);
  Future<List<FabricSelectionRecord>> listVisitFabrics(String visitId);
}

class HttpQuotationRepository implements QuotationRepository {
  const HttpQuotationRepository(this._dio);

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
  Future<PaginatedAdminList<QuotationModel>> listQuotations({
    int page = 1,
    int limit = 25,
    String? status,
    String? customerId,
    String? search,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/quotations',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (status != null && status.isNotEmpty) 'status': status,
            if (customerId != null && customerId.isNotEmpty) 'customerId': customerId,
            if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          },
        );
        final map = res.data as Map<String, dynamic>;
        final rawItems = map['data'] as List<dynamic>? ?? const <dynamic>[];
        final rawMeta = map['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{};
        return PaginatedAdminList<QuotationModel>(
          items: rawItems
              .whereType<Map<String, dynamic>>()
              .map(QuotationModel.fromJson)
              .toList(),
          meta: AdminPaginationMeta.fromJson(rawMeta),
        );
      });

  @override
  Future<QuotationModel> getQuotation(String id) => _guard(() async {
        final res = await _dio.get<dynamic>('/quotations/$id');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationModel.fromJson(data);
      });

  @override
  Future<List<QuotationModel>> listRevisions(String id) => _guard(() async {
        final res = await _dio.get<dynamic>('/quotations/$id/revisions');
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(QuotationModel.fromJson)
            .toList();
      });

  @override
  Future<QuotationModel> createQuotation({
    required String customerId,
    String? siteVisitId,
    required int installationChargeMinor,
    required int additionalChargeMinor,
    required int discountMinor,
    required double gstRatePercent,
    int validDays = 15,
    String? validUntil,
    String? termsAndConditions,
    String? notes,
    required List<QuotationLineInput> items,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/quotations',
          data: <String, dynamic>{
            'customerId': customerId,
            'siteVisitId': siteVisitId,
            'installationChargeMinor': installationChargeMinor,
            'additionalChargeMinor': additionalChargeMinor,
            'discountMinor': discountMinor,
            'gstRatePercent': gstRatePercent,
            'validDays': validDays,
            if (validUntil != null && validUntil.trim().isNotEmpty)
              'validUntil': validUntil.trim(),
            if (termsAndConditions != null && termsAndConditions.trim().isNotEmpty)
              'termsAndConditions': termsAndConditions.trim(),
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
            'items': items.map((e) => e.toJson()).toList(),
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationModel.fromJson(data);
      });

  @override
  Future<QuotationModel> updateDraftQuotation(
    String id, {
    String? siteVisitId,
    required int installationChargeMinor,
    required int additionalChargeMinor,
    required int discountMinor,
    required double gstRatePercent,
    String? validUntil,
    String? termsAndConditions,
    String? notes,
    required List<QuotationLineInput> items,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/quotations/$id',
          data: <String, dynamic>{
            'siteVisitId': siteVisitId,
            'installationChargeMinor': installationChargeMinor,
            'additionalChargeMinor': additionalChargeMinor,
            'discountMinor': discountMinor,
            'gstRatePercent': gstRatePercent,
            if (validUntil != null && validUntil.trim().isNotEmpty)
              'validUntil': validUntil.trim(),
            'termsAndConditions': termsAndConditions?.trim(),
            'notes': notes?.trim(),
            'items': items.map((e) => e.toJson()).toList(),
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationModel.fromJson(data);
      });

  @override
  Future<QuotationModel> reviseQuotation(
    String id, {
    required String revisionReason,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/quotations/$id/revise',
          data: <String, dynamic>{'revisionReason': revisionReason.trim()},
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationModel.fromJson(data);
      });

  @override
  Future<QuotationModel> updateStatus(String id, {required String status}) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/quotations/$id/status',
          data: <String, dynamic>{'status': status},
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationModel.fromJson(data);
      });

  @override
  Future<QuotationShareResult> shareQuotation(
    String id, {
    required String channel,
    String? recipient,
    String? message,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/quotations/$id/share',
          data: <String, dynamic>{
            'channel': channel,
            if (recipient != null && recipient.trim().isNotEmpty)
              'recipient': recipient.trim(),
            if (message != null && message.trim().isNotEmpty)
              'message': message.trim(),
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return QuotationShareResult.fromJson(data);
      });

  @override
  Future<Uint8List> downloadPdfBytes(String id) => _guard(() async {
        final res = await _dio.get<List<int>>(
          '/quotations/$id/pdf',
          options: Options(responseType: ResponseType.bytes),
        );
        return Uint8List.fromList(res.data ?? const <int>[]);
      });

  @override
  Future<AdminOrder> convertToOrder(String quotationId) => _guard(() async {
        final res = await _dio.post<dynamic>('/orders/from-quotation/$quotationId');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminOrder.fromJson(data);
      });

  @override
  Future<List<SiteVisitRecord>> listSiteVisits() => _guard(() async {
        final res = await _dio.get<dynamic>(
          '/site-visits',
          queryParameters: const <String, dynamic>{'limit': 50},
        );
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(SiteVisitRecord.fromJson)
            .toList();
      });

  @override
  Future<List<RoomMeasurementRecord>> listVisitMeasurements(String visitId) =>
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
  Future<List<FabricSelectionRecord>> listVisitFabrics(String visitId) =>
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
}

final quotationRepositoryProvider = Provider<QuotationRepository>((ref) {
  return HttpQuotationRepository(ref.watch(dioProvider));
});
