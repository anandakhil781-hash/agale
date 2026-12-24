import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../models/api_response.dart';
import '../models/health_status.dart';

/// Shared service verifying connectivity to the Nikkoo Curtains backend.
class HealthService {
  const HealthService(this._apiClient);

  final ApiClient _apiClient;

  Future<HealthStatus> check() {
    return _apiClient.get<HealthStatus>(
      '/health',
      parser: (json) {
        if (json is! Map<String, dynamic>) {
          throw const FormatException('Invalid health response payload');
        }
        return ApiResponse<HealthStatus>.fromJson(
          json,
          HealthStatus.fromJson,
        ).data;
      },
    );
  }
}

final healthServiceProvider = Provider<HealthService>((ref) {
  return HealthService(ref.watch(apiClientProvider));
});
