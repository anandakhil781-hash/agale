import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../models/admin_models.dart';

abstract class AdminRepository {
  Future<DashboardSummary> getDashboardSummary();

  Future<PaginatedAdminList<AdminLead>> listLeads({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    String? sortBy,
    String sortOrder = 'desc',
  });
  Future<AdminLeadDetail> getLeadDetail(String id);
  Future<AdminLead> updateLead(
    String id, {
    String? status,
    String? assignedToId,
    int? estimatedBudgetMinor,
    String? notes,
  });

  Future<PaginatedAdminList<AdminAppointment>> listAppointments({
    int page = 1,
    int limit = 50,
    String? status,
    String? dateFrom,
    String? dateTo,
  });
  Future<AdminAppointment> assignAppointment(String id, String assignedToId);
  Future<AdminAppointment> updateAppointmentStatus(
    String id, {
    required String status,
    String? scheduledDate,
    String? timeSlot,
    String? internalNotes,
  });

  Future<PaginatedAdminList<AdminTeamMember>> listTeam({
    int page = 1,
    int limit = 50,
    String? role,
    bool? isActive,
  });
  Future<AdminTeamMember> createTeamMember({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  });
  Future<AdminTeamMember> updateTeamMember(
    String id, {
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
  });
  Future<TeamWorkload> getTeamWorkload(String id);

  Future<PaginatedAdminList<AdminCustomer>> listCustomers({
    int page = 1,
    int limit = 50,
    String? search,
  });
  Future<AdminCustomer> updateCustomerPreferences(
    String customerId, {
    required bool whatsappOptIn,
    required bool emailOptIn,
    required String preferredChannel,
  });

  Future<PaginatedAdminList<AdminOrder>> listOrders({
    int page = 1,
    int limit = 25,
    String? status,
  });
  Future<AdminOrder> updateOrderStatus(
    String id, {
    required String status,
    String? installerId,
    String? installationDate,
    String? handoverReceivedBy,
    String? handoverNotes,
    String? notes,
  });
  Future<List<AdminPaymentRecord>> listOrderPayments(String orderId);
  Future<AdminOrder> recordOrderPayment(
    String orderId, {
    required int amountMinor,
    required String method,
    String? reference,
    String? notes,
  });
}

class HttpAdminRepository implements AdminRepository {
  const HttpAdminRepository(this._dio);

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

  PaginatedAdminList<T> _parsePaginated<T>(
    dynamic body,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final map = body as Map<String, dynamic>;
    final rawItems = map['data'] as List<dynamic>? ?? const <dynamic>[];
    final rawMeta = map['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return PaginatedAdminList<T>(
      items: rawItems.whereType<Map<String, dynamic>>().map(fromJson).toList(),
      meta: AdminPaginationMeta.fromJson(rawMeta),
    );
  }

  @override
  Future<DashboardSummary> getDashboardSummary() => _guard(() async {
        final res = await _dio.get<dynamic>('/dashboard/summary');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return DashboardSummary.fromJson(data);
      });

  @override
  Future<PaginatedAdminList<AdminLead>> listLeads({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    String? sortBy,
    String sortOrder = 'desc',
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/leads',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            'sortOrder': sortOrder,
            if (status != null && status.isNotEmpty) 'status': status,
            if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
            if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
          },
        );
        return _parsePaginated(res.data, AdminLead.fromJson);
      });

  @override
  Future<AdminLeadDetail> getLeadDetail(String id) => _guard(() async {
        final res = await _dio.get<dynamic>('/leads/$id');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminLeadDetail.fromJson(data);
      });

  @override
  Future<AdminLead> updateLead(
    String id, {
    String? status,
    String? assignedToId,
    int? estimatedBudgetMinor,
    String? notes,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/leads/$id',
          data: <String, dynamic>{
            'status': ?status,
            'assignedToId': ?assignedToId,
            'estimatedBudgetMinor': ?estimatedBudgetMinor,
            'notes': ?notes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminLead.fromJson(data);
      });

  @override
  Future<PaginatedAdminList<AdminAppointment>> listAppointments({
    int page = 1,
    int limit = 50,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/appointments',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (status != null && status.isNotEmpty) 'status': status,
            'dateFrom': ?dateFrom,
            'dateTo': ?dateTo,
          },
        );
        return _parsePaginated(res.data, AdminAppointment.fromJson);
      });

  @override
  Future<AdminAppointment> assignAppointment(String id, String assignedToId) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/appointments/$id/assign',
          data: <String, dynamic>{'assignedToId': assignedToId},
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminAppointment.fromJson(data);
      });

  @override
  Future<AdminAppointment> updateAppointmentStatus(
    String id, {
    required String status,
    String? scheduledDate,
    String? timeSlot,
    String? internalNotes,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/appointments/$id/status',
          data: <String, dynamic>{
            'status': status,
            'scheduledDate': ?scheduledDate,
            'timeSlot': ?timeSlot,
            'internalNotes': ?internalNotes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminAppointment.fromJson(data);
      });

  @override
  Future<PaginatedAdminList<AdminTeamMember>> listTeam({
    int page = 1,
    int limit = 50,
    String? role,
    bool? isActive,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/team',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            'role': ?role,
            if (isActive != null) 'isActive': isActive.toString(),
          },
        );
        return _parsePaginated(res.data, AdminTeamMember.fromJson);
      });

  @override
  Future<AdminTeamMember> createTeamMember({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/team',
          data: <String, dynamic>{
            'fullName': fullName,
            'email': email,
            'phone': phone,
            'password': password,
            'role': role,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminTeamMember.fromJson(data);
      });

  @override
  Future<AdminTeamMember> updateTeamMember(
    String id, {
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/team/$id',
          data: <String, dynamic>{
            'fullName': ?fullName,
            'phone': ?phone,
            'role': ?role,
            'isActive': ?isActive,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminTeamMember.fromJson(data);
      });

  @override
  Future<TeamWorkload> getTeamWorkload(String id) => _guard(() async {
        final res = await _dio.get<dynamic>('/team/$id/workload');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return TeamWorkload.fromJson(data);
      });

  @override
  Future<PaginatedAdminList<AdminCustomer>> listCustomers({
    int page = 1,
    int limit = 50,
    String? search,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/customers',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          },
        );
        return _parsePaginated(res.data, AdminCustomer.fromJson);
      });

  @override
  Future<AdminCustomer> updateCustomerPreferences(
    String customerId, {
    required bool whatsappOptIn,
    required bool emailOptIn,
    required String preferredChannel,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/customers/$customerId/preferences',
          data: <String, dynamic>{
            'whatsappOptIn': whatsappOptIn,
            'emailOptIn': emailOptIn,
            'preferredChannel': preferredChannel,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminCustomer.fromJson(data);
      });

  @override
  Future<PaginatedAdminList<AdminOrder>> listOrders({
    int page = 1,
    int limit = 25,
    String? status,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/orders',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (status != null && status.isNotEmpty) 'status': status,
          },
        );
        return _parsePaginated(res.data, AdminOrder.fromJson);
      });

  @override
  Future<AdminOrder> updateOrderStatus(
    String id, {
    required String status,
    String? installerId,
    String? installationDate,
    String? handoverReceivedBy,
    String? handoverNotes,
    String? notes,
  }) =>
      _guard(() async {
        final res = await _dio.patch<dynamic>(
          '/orders/$id/status',
          data: <String, dynamic>{
            'status': status,
            'installerId': ?installerId,
            'installationDate': ?installationDate,
            'handoverReceivedBy': ?handoverReceivedBy,
            'handoverNotes': ?handoverNotes,
            'notes': ?notes,
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminOrder.fromJson(data);
      });

  @override
  Future<List<AdminPaymentRecord>> listOrderPayments(String orderId) =>
      _guard(() async {
        final res = await _dio.get<dynamic>('/orders/$orderId/payments');
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(AdminPaymentRecord.fromJson)
            .toList();
      });

  @override
  Future<AdminOrder> recordOrderPayment(
    String orderId, {
    required int amountMinor,
    required String method,
    String? reference,
    String? notes,
  }) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(
          '/orders/$orderId/payments',
          data: <String, dynamic>{
            'amountMinor': amountMinor,
            'method': method,
            if (reference != null && reference.trim().isNotEmpty)
              'reference': reference.trim(),
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AdminOrder.fromJson(
          data['order'] as Map<String, dynamic>? ?? const <String, dynamic>{},
        );
      });
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return HttpAdminRepository(ref.watch(dioProvider));
});

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) {
  return ref.watch(adminRepositoryProvider).getDashboardSummary();
});
