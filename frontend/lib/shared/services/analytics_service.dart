import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';

class AnalyticsCategoryBreakdown {
  const AnalyticsCategoryBreakdown({
    required this.category,
    required this.views,
  });

  factory AnalyticsCategoryBreakdown.fromJson(Map<String, dynamic> json) {
    return AnalyticsCategoryBreakdown(
      category: json['category'] as String? ?? '',
      views: (json['views'] as num?)?.toInt() ?? 0,
    );
  }

  final String category;
  final int views;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.windowDays,
    required this.websiteVisits,
    required this.uniqueSessions,
    required this.categoryViews,
    required this.categoryBreakdown,
    required this.whatsappClicks,
    required this.bookingFormStarts,
    required this.bookingSubmissions,
    required this.bookingConversionRatePercent,
    required this.visitToBookingRatePercent,
  });

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final rawBreakdown =
        json['categoryBreakdown'] as List<dynamic>? ?? const <dynamic>[];
    return AnalyticsSummary(
      windowDays: (json['windowDays'] as num?)?.toInt() ?? 30,
      websiteVisits: (json['websiteVisits'] as num?)?.toInt() ?? 0,
      uniqueSessions: (json['uniqueSessions'] as num?)?.toInt() ?? 0,
      categoryViews: (json['categoryViews'] as num?)?.toInt() ?? 0,
      categoryBreakdown: rawBreakdown
          .whereType<Map<String, dynamic>>()
          .map(AnalyticsCategoryBreakdown.fromJson)
          .toList(),
      whatsappClicks: (json['whatsappClicks'] as num?)?.toInt() ?? 0,
      bookingFormStarts: (json['bookingFormStarts'] as num?)?.toInt() ?? 0,
      bookingSubmissions: (json['bookingSubmissions'] as num?)?.toInt() ?? 0,
      bookingConversionRatePercent:
          (json['bookingConversionRatePercent'] as num?)?.toDouble() ?? 0,
      visitToBookingRatePercent:
          (json['visitToBookingRatePercent'] as num?)?.toDouble() ?? 0,
    );
  }

  final int windowDays;
  final int websiteVisits;
  final int uniqueSessions;
  final int categoryViews;
  final List<AnalyticsCategoryBreakdown> categoryBreakdown;
  final int whatsappClicks;
  final int bookingFormStarts;
  final int bookingSubmissions;
  final double bookingConversionRatePercent;
  final double visitToBookingRatePercent;
}

abstract class AnalyticsService {
  Future<void> trackEvent({
    required String eventType,
    required String path,
    String? categorySlug,
    Map<String, dynamic>? metadata,
  });

  Future<AnalyticsSummary> getSummary({int days = 30});
}

class HttpAnalyticsService implements AnalyticsService {
  HttpAnalyticsService(this._dio)
      : _sessionId = _generateSessionId();

  final Dio _dio;
  final String _sessionId;

  static String _generateSessionId() {
    final rng = Random();
    return List<int>.generate(8, (_) => rng.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  @override
  Future<void> trackEvent({
    required String eventType,
    required String path,
    String? categorySlug,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/analytics/events',
        data: <String, dynamic>{
          'eventType': eventType,
          'path': path,
          'categorySlug': ?categorySlug,
          'sessionId': _sessionId,
          'metadata': ?metadata,
        },
      );
    } catch (_) {
      // Analytics telemetry is best-effort and must never interrupt user journeys.
    }
  }

  @override
  Future<AnalyticsSummary> getSummary({int days = 30}) async {
    final res = await _dio.get<dynamic>(
      '/analytics/summary',
      queryParameters: <String, dynamic>{'days': days},
    );
    final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return AnalyticsSummary.fromJson(data);
  }
}

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return HttpAnalyticsService(ref.watch(dioProvider));
});

final analyticsSummaryProvider = FutureProvider<AnalyticsSummary>((ref) {
  return ref.watch(analyticsServiceProvider).getSummary();
});
