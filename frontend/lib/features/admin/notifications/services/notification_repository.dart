import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/network/dio_client.dart';
import '../../models/admin_models.dart';
import '../models/notification_models.dart';

abstract class NotificationRepository {
  Future<NotificationProviderStatus> getProviderStatus();
  Future<List<NotificationTemplateModel>> listTemplates();
  Future<PaginatedAdminList<NotificationLogModel>> listNotifications({
    int page = 1,
    int limit = 25,
    String? channel,
    String? audience,
    String? status,
  });
  Future<NotificationLogModel> dispatchById(String id);
  Future<int> sweepReminders({int reminderWindowHours = 48});
  Future<({int processed, int sent, int failed})> retryDue();
  Future<AppointmentCalendarLinks> getAppointmentCalendarLinks(String appointmentId);
  Future<CalendarFeedTokenInfo> generateCalendarFeedToken();
}

class HttpNotificationRepository implements NotificationRepository {
  const HttpNotificationRepository(this._dio);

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
  Future<NotificationProviderStatus> getProviderStatus() => _guard(() async {
        final res = await _dio.get<dynamic>('/notifications/providers');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return NotificationProviderStatus.fromJson(data);
      });

  @override
  Future<List<NotificationTemplateModel>> listTemplates() => _guard(() async {
        final res = await _dio.get<dynamic>('/notifications/templates');
        final raw = (res.data as Map<String, dynamic>)['data'] as List<dynamic>? ??
            const <dynamic>[];
        return raw
            .whereType<Map<String, dynamic>>()
            .map(NotificationTemplateModel.fromJson)
            .toList();
      });

  @override
  Future<PaginatedAdminList<NotificationLogModel>> listNotifications({
    int page = 1,
    int limit = 25,
    String? channel,
    String? audience,
    String? status,
  }) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/notifications',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (channel != null && channel.isNotEmpty) 'channel': channel,
            if (audience != null && audience.isNotEmpty) 'audience': audience,
            if (status != null && status.isNotEmpty) 'status': status,
          },
        );
        final map = res.data as Map<String, dynamic>;
        final rawItems = map['data'] as List<dynamic>? ?? const <dynamic>[];
        final rawMeta = map['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{};
        return PaginatedAdminList<NotificationLogModel>(
          items: rawItems
              .whereType<Map<String, dynamic>>()
              .map(NotificationLogModel.fromJson)
              .toList(),
          meta: AdminPaginationMeta.fromJson(rawMeta),
        );
      });

  @override
  Future<NotificationLogModel> dispatchById(String id) => _guard(() async {
        final res = await _dio.post<dynamic>('/notifications/$id/dispatch');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return NotificationLogModel.fromJson(data);
      });

  @override
  Future<int> sweepReminders({int reminderWindowHours = 48}) => _guard(() async {
        final res = await _dio.post<dynamic>(
          '/notifications/sweep-reminders',
          data: <String, dynamic>{'reminderWindowHours': reminderWindowHours},
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return (data['queuedCount'] as num?)?.toInt() ?? 0;
      });

  @override
  Future<({int processed, int sent, int failed})> retryDue() => _guard(() async {
        final res = await _dio.post<dynamic>('/notifications/retry-due');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return (
          processed: (data['processed'] as num?)?.toInt() ?? 0,
          sent: (data['sent'] as num?)?.toInt() ?? 0,
          failed: (data['failed'] as num?)?.toInt() ?? 0,
        );
      });

  @override
  Future<AppointmentCalendarLinks> getAppointmentCalendarLinks(
    String appointmentId,
  ) =>
      _guard(() async {
        final res = await _dio.get<dynamic>(
          '/appointments/$appointmentId/calendar-links',
        );
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AppointmentCalendarLinks.fromJson(data);
      });

  @override
  Future<CalendarFeedTokenInfo> generateCalendarFeedToken() => _guard(() async {
        final res = await _dio.post<dynamic>('/integrations/calendar/token');
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return CalendarFeedTokenInfo.fromJson(data);
      });
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return HttpNotificationRepository(ref.watch(dioProvider));
});
