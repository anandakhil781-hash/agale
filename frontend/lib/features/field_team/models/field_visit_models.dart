import '../../admin/models/admin_models.dart';

class FieldDashboardData {
  const FieldDashboardData({
    required this.todaysCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.pendingUpdatesCount,
    required this.todaysAppointments,
    required this.upcomingAppointments,
    required this.completedAppointments,
    required this.pendingVisitUpdates,
  });

  factory FieldDashboardData.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    List<AdminAppointment> parseAppts(String key) {
      final raw = json[key] as List<dynamic>? ?? const <dynamic>[];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AdminAppointment.fromJson)
          .toList();
    }

    return FieldDashboardData(
      todaysCount: (counts['todaysAppointments'] as num?)?.toInt() ?? 0,
      upcomingCount: (counts['upcomingAppointments'] as num?)?.toInt() ?? 0,
      completedCount: (counts['completedAppointments'] as num?)?.toInt() ?? 0,
      pendingUpdatesCount: (counts['pendingVisitUpdates'] as num?)?.toInt() ?? 0,
      todaysAppointments: parseAppts('todaysAppointments'),
      upcomingAppointments: parseAppts('upcomingAppointments'),
      completedAppointments: parseAppts('completedAppointments'),
      pendingVisitUpdates: parseAppts('pendingVisitUpdates'),
    );
  }

  final int todaysCount;
  final int upcomingCount;
  final int completedCount;
  final int pendingUpdatesCount;
  final List<AdminAppointment> todaysAppointments;
  final List<AdminAppointment> upcomingAppointments;
  final List<AdminAppointment> completedAppointments;
  final List<AdminAppointment> pendingVisitUpdates;
}

class SiteVisitRecord {
  const SiteVisitRecord({
    required this.id,
    required this.appointmentId,
    required this.surveyorId,
    required this.status,
    this.arrivedAt,
    this.completedAt,
    this.customerPreferences,
    this.budgetExpectation,
    this.summaryNotes,
    this.sitePhotoKeys = const <String>[],
    this.measurementCount = 0,
    this.fabricSelectionCount = 0,
  });

  factory SiteVisitRecord.fromJson(Map<String, dynamic> json) {
    return SiteVisitRecord(
      id: json['id'] as String? ?? '',
      appointmentId: json['appointmentId'] as String? ?? '',
      surveyorId: json['surveyorId'] as String? ?? '',
      status: json['status'] as String? ?? 'IN_PROGRESS',
      arrivedAt: json['arrivedAt'] as String?,
      completedAt: json['completedAt'] as String?,
      customerPreferences: json['customerPreferences'] as String?,
      budgetExpectation: json['budgetExpectation'] as String?,
      summaryNotes: json['summaryNotes'] as String?,
      sitePhotoKeys: (json['sitePhotoKeys'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      measurementCount: (json['measurementCount'] as num?)?.toInt() ?? 0,
      fabricSelectionCount: (json['fabricSelectionCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String appointmentId;
  final String surveyorId;
  final String status;
  final String? arrivedAt;
  final String? completedAt;
  final String? customerPreferences;
  final String? budgetExpectation;
  final String? summaryNotes;
  final List<String> sitePhotoKeys;
  final int measurementCount;
  final int fabricSelectionCount;

  bool get isSubmitted => status == 'SUBMITTED';
}

class RoomMeasurementRecord {
  const RoomMeasurementRecord({
    required this.id,
    required this.siteVisitId,
    required this.roomName,
    required this.windowLabel,
    required this.productRequirement,
    required this.widthValue,
    required this.heightValue,
    required this.unit,
    required this.widthMm,
    required this.heightMm,
    required this.mountType,
    this.motorized = false,
    this.fullnessRatio,
    this.notes,
  });

  factory RoomMeasurementRecord.fromJson(Map<String, dynamic> json) {
    return RoomMeasurementRecord(
      id: json['id'] as String? ?? '',
      siteVisitId: json['siteVisitId'] as String? ?? '',
      roomName: json['roomName'] as String? ?? '',
      windowLabel: json['windowLabel'] as String? ?? '',
      productRequirement: json['productRequirement'] as String? ?? 'Curtains',
      widthValue: (json['widthValue'] as num?)?.toDouble() ?? 0,
      heightValue: (json['heightValue'] as num?)?.toDouble() ?? 0,
      unit: json['unit'] as String? ?? 'MM',
      widthMm: (json['widthMm'] as num?)?.toInt() ?? 0,
      heightMm: (json['heightMm'] as num?)?.toInt() ?? 0,
      mountType: json['mountType'] as String? ?? 'OUTSIDE',
      motorized: json['motorized'] as bool? ?? false,
      fullnessRatio: (json['fullnessRatio'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
    );
  }

  final String id;
  final String siteVisitId;
  final String roomName;
  final String windowLabel;
  final String productRequirement;
  final double widthValue;
  final double heightValue;
  final String unit;
  final int widthMm;
  final int heightMm;
  final String mountType;
  final bool motorized;
  final double? fullnessRatio;
  final String? notes;
}

class FabricSelectionRecord {
  const FabricSelectionRecord({
    required this.id,
    required this.siteVisitId,
    this.measurementId,
    required this.roomName,
    this.fabricName,
    this.colourPreference,
    this.finishPreference,
    required this.liningType,
    this.trackOrRodType,
    this.pleatStyle,
    this.notes,
  });

  factory FabricSelectionRecord.fromJson(Map<String, dynamic> json) {
    return FabricSelectionRecord(
      id: json['id'] as String? ?? '',
      siteVisitId: json['siteVisitId'] as String? ?? '',
      measurementId: json['measurementId'] as String?,
      roomName: json['roomName'] as String? ?? '',
      fabricName: json['fabricName'] as String?,
      colourPreference: json['colourPreference'] as String?,
      finishPreference: json['finishPreference'] as String?,
      liningType: json['liningType'] as String? ?? 'NONE',
      trackOrRodType: json['trackOrRodType'] as String?,
      pleatStyle: json['pleatStyle'] as String?,
      notes: json['notes'] as String?,
    );
  }

  final String id;
  final String siteVisitId;
  final String? measurementId;
  final String roomName;
  final String? fabricName;
  final String? colourPreference;
  final String? finishPreference;
  final String liningType;
  final String? trackOrRodType;
  final String? pleatStyle;
  final String? notes;
}
