import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/features/admin/models/admin_models.dart';
import 'package:nikkoo_curtains/features/auth/models/auth_models.dart';
import 'package:nikkoo_curtains/features/auth/services/auth_service.dart';
import 'package:nikkoo_curtains/features/booking/models/booking_models.dart';
import 'package:nikkoo_curtains/features/field_team/models/field_visit_models.dart';
import 'package:nikkoo_curtains/features/field_team/services/field_visit_repository.dart';

class _FieldAuthService implements AuthService {
  @override
  Future<AuthSession> login({required String email, required String password}) async {
    return AuthSession(
      accessToken: 'field-token',
      user: AuthUser(
        id: 'tm-1',
        fullName: 'Karthik Field Member',
        email: email,
        phone: '+919800000010',
        role: StaffRole.teamMember,
      ),
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> refresh() => throw UnimplementedError();
}

class _FakeFieldVisitRepository implements FieldVisitRepository {
  SiteVisitRecord? visit;
  final List<RoomMeasurementRecord> measurements = <RoomMeasurementRecord>[];
  final List<FabricSelectionRecord> fabrics = <FabricSelectionRecord>[];

  AdminAppointment get _appt => const AdminAppointment(
        id: 'appt-1',
        bookingReference: 'NK-BK-20261222-OWN001',
        customerId: 'cust-1',
        customerName: 'Aarav Menon',
        customerPhone: '+919876543210',
        customerWhatsapp: '+919876543210',
        assignedToId: 'tm-1',
        scheduledDate: '2026-12-22',
        timeSlot: 'Morning (10:00 AM - 12:30 PM)',
        propertyLocation: 'Jayanagar, Bengaluru',
        address: '14 4th Block, Jayanagar',
        mapDirectionsUrl: 'https://www.google.com/maps/search/?api=1&query=Jayanagar',
        propertyType: 'APARTMENT',
        homeStage: 'NEW_HOUSE',
        roomCount: 3,
        productInterests: ['Curtains', 'Roman blinds'],
        customerPhotoKeys: ['uploads/upl_1'],
        status: 'ASSIGNED',
        customerNotes: 'Call at security gate',
      );

  @override
  Future<FieldDashboardData> getDashboard() async {
    return FieldDashboardData(
      todaysCount: 1,
      upcomingCount: 1,
      completedCount: visit?.isSubmitted == true ? 1 : 0,
      pendingUpdatesCount: visit?.isSubmitted == true ? 0 : 1,
      todaysAppointments: [_appt],
      upcomingAppointments: [_appt],
      completedAppointments: visit?.isSubmitted == true ? [_appt] : const [],
      pendingVisitUpdates: visit?.isSubmitted == true ? const [] : [_appt],
    );
  }

  @override
  Future<AdminAppointment> getAppointment(String appointmentId) async => _appt;

  @override
  Future<SiteVisitRecord?> findVisitByAppointment(String appointmentId) async => visit;

  @override
  Future<SiteVisitRecord> startVisit(String appointmentId) async {
    visit = SiteVisitRecord(
      id: 'visit-1',
      appointmentId: appointmentId,
      surveyorId: 'tm-1',
      status: 'IN_PROGRESS',
      arrivedAt: '2026-12-22T10:15:00.000Z',
    );
    return visit!;
  }

  @override
  Future<SiteVisitRecord> updateVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) async {
    visit = SiteVisitRecord(
      id: visitId,
      appointmentId: 'appt-1',
      surveyorId: 'tm-1',
      status: visit?.status ?? 'IN_PROGRESS',
      arrivedAt: visit?.arrivedAt,
      customerPreferences: customerPreferences,
      budgetExpectation: budgetExpectation,
      summaryNotes: summaryNotes,
    );
    return visit!;
  }

  @override
  Future<SiteVisitRecord> uploadSitePhotos(
    String visitId,
    List<RoomPhotoDraft> photos,
  ) async {
    return visit!;
  }

  @override
  Future<SiteVisitRecord> submitVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) async {
    visit = SiteVisitRecord(
      id: visitId,
      appointmentId: 'appt-1',
      surveyorId: 'tm-1',
      status: 'SUBMITTED',
      arrivedAt: visit?.arrivedAt,
      completedAt: '2026-12-22T11:15:00.000Z',
      customerPreferences: customerPreferences,
      budgetExpectation: budgetExpectation,
      summaryNotes: summaryNotes,
    );
    return visit!;
  }

  @override
  Future<List<RoomMeasurementRecord>> listMeasurements(String visitId) async =>
      measurements;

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
  }) async {
    final rec = RoomMeasurementRecord(
      id: 'm-${measurements.length + 1}',
      siteVisitId: siteVisitId,
      roomName: roomName,
      windowLabel: windowLabel,
      productRequirement: productRequirement,
      widthValue: widthValue,
      heightValue: heightValue,
      unit: unit,
      widthMm: (widthValue * 25.4).round(),
      heightMm: (heightValue * 25.4).round(),
      mountType: mountType,
      motorized: motorized,
      notes: notes,
    );
    measurements.add(rec);
    return rec;
  }

  @override
  Future<void> deleteMeasurement(String id) async {
    measurements.removeWhere((m) => m.id == id);
  }

  @override
  Future<List<FabricSelectionRecord>> listFabricSelections(String visitId) async =>
      fabrics;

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
  }) async {
    final rec = FabricSelectionRecord(
      id: 'f-${fabrics.length + 1}',
      siteVisitId: siteVisitId,
      measurementId: measurementId,
      roomName: roomName,
      fabricName: fabricName,
      colourPreference: colourPreference,
      finishPreference: finishPreference,
      liningType: liningType,
    );
    fabrics.add(rec);
    return rec;
  }

  @override
  Future<void> deleteFabricSelection(String id) async {
    fabrics.removeWhere((f) => f.id == id);
  }
}

void main() {
  testWidgets('Field Team Member completes full site visit with measurements, fabrics, and notes',
      (tester) async {
    final fieldRepo = _FakeFieldVisitRepository();

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_FieldAuthService()),
          fieldVisitRepositoryProvider.overrideWithValue(fieldRepo),
        ],
        child: const NikkooApp(useGoogleFonts: false),
      ),
    );
    await tester.pumpAndSettle();

    final adminLink = find.text('Admin Portal');
    await tester.ensureVisible(adminLink);
    await tester.tap(adminLink);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'karthik@nikkoo.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'StrongPass!2026');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Verify Field Team Dashboard KPIs
    expect(find.text("Today's Appointments"), findsOneWidget);
    expect(find.text('Upcoming Appointments'), findsOneWidget);
    expect(find.text('Completed Appointments'), findsOneWidget);
    expect(find.text('Pending Visit Updates'), findsOneWidget);

    await tester.tap(find.text('Open Visit'));
    await tester.pumpAndSettle();

    // Verify Appointment details
    expect(find.text('Aarav Menon'), findsOneWidget);
    expect(find.text('Map Directions'), findsOneWidget);
    expect(find.text('Special Instructions: Call at security gate'), findsOneWidget);

    // Mark arrival
    await tester.tap(find.text('Mark Arrival'));
    await tester.pumpAndSettle();
    expect(find.text('ARRIVED • IN PROGRESS'), findsOneWidget);

    // Add measurement
    final addMeasBtn = find.text('Add Measurement');
    await tester.ensureVisible(addMeasBtn);
    await tester.tap(addMeasBtn);
    await tester.pumpAndSettle();
    final measFields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(measFields.at(2), '120');
    await tester.enterText(measFields.at(3), '96');
    final saveMeasBtn = find.text('Save Measurement');
    await tester.ensureVisible(saveMeasBtn);
    await tester.tap(saveMeasBtn);
    await tester.pumpAndSettle();
    expect(find.text('Window 1 • Curtains'), findsOneWidget);

    // Add fabric selection
    final addFabricBtn = find.text('Add Fabric Selection');
    await tester.ensureVisible(addFabricBtn);
    await tester.tap(addFabricBtn);
    await tester.pumpAndSettle();
    final fabFields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fabFields.at(1), 'Cloud Linen Sheer');
    await tester.enterText(fabFields.at(2), 'Warm Ivory');
    await tester.enterText(fabFields.at(3), 'Matte Slub');
    final saveFabBtn = find.text('Save Selection');
    await tester.ensureVisible(saveFabBtn);
    await tester.tap(saveFabBtn);
    await tester.pumpAndSettle();
    expect(find.text('Living Room • Cloud Linen Sheer'), findsOneWidget);

    // Complete visit
    final completeBtn = find.text('Mark Visit Completed');
    await tester.ensureVisible(completeBtn);
    await tester.tap(completeBtn);
    await tester.pumpAndSettle();

    expect(find.text('VISIT COMPLETED'), findsOneWidget);
    expect(fieldRepo.visit?.isSubmitted, isTrue);
    expect(fieldRepo.measurements, hasLength(1));
    expect(fieldRepo.fabrics, hasLength(1));
  });
}
