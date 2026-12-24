/// API health payload model returned by `/api/v1/health`.
class HealthStatus {
  const HealthStatus({
    required this.service,
    required this.status,
    required this.environment,
    required this.timestamp,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      service: json['service'] as String? ?? 'unknown',
      status: json['status'] as String? ?? 'unknown',
      environment: json['environment'] as String? ?? 'unknown',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final String service;
  final String status;
  final String environment;
  final DateTime timestamp;
}
