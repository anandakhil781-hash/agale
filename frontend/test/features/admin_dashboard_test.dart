import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/core/router/app_routes.dart';
import 'package:nikkoo_curtains/features/admin/models/admin_models.dart';
import 'package:nikkoo_curtains/features/admin/services/admin_repository.dart';
import 'package:nikkoo_curtains/features/auth/models/auth_models.dart';
import 'package:nikkoo_curtains/features/auth/services/auth_service.dart';
import 'package:nikkoo_curtains/features/booking/models/booking_models.dart';
import 'package:nikkoo_curtains/features/field_team/models/field_visit_models.dart';
import 'package:nikkoo_curtains/features/field_team/services/field_visit_repository.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService(this.roleToLogin);

  final StaffRole roleToLogin;

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    return AuthSession(
      accessToken: 'fake-jwt-token',
      user: AuthUser(
        id: 'u-1',
        fullName: 'Test ${roleToLogin.displayLabel}',
        email: email,
        phone: '+919800000001',
        role: roleToLogin,
      ),
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> refresh() => throw UnimplementedError();
}

class _FakeAdminRepository implements AdminRepository {
  String lastLeadStatus = 'NEW';
  String lastAppointmentStatus = 'REQUESTED';

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    return const DashboardSummary(
      totalLeads: 14,
      newEnquiries: 4,
      upcomingAppointments: 6,
      completedVisits: 5,
      pendingQuotations: 3,
      approvedQuotations: 2,
      activeOrders: 4,
      pendingInstallations: 2,
    );
  }

  @override
  Future<PaginatedAdminList<AdminLead>> listLeads({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    String? sortBy,
    String sortOrder = 'desc',
  }) async {
    return PaginatedAdminList<AdminLead>(
      items: [
        AdminLead(
          id: 'lead-1',
          customerId: 'cust-1',
          customerName: 'Meera Nair',
          source: 'WEBSITE_BOOKING',
          status: lastLeadStatus,
          notes: 'Living room curtains',
          createdAt: '2026-12-22T10:00:00.000Z',
        ),
      ],
      meta: const AdminPaginationMeta(page: 1, limit: 20, total: 1, totalPages: 1),
    );
  }

  @override
  Future<AdminLeadDetail> getLeadDetail(String id) async {
    return AdminLeadDetail(
      lead: AdminLead(
        id: id,
        customerId: 'cust-1',
        customerName: 'Meera Nair',
        source: 'WEBSITE_BOOKING',
        status: lastLeadStatus,
        notes: 'Living room curtains',
        createdAt: '2026-12-22T10:00:00.000Z',
      ),
      customer: const AdminCustomer(
        id: 'cust-1',
        fullName: 'Meera Nair',
        phone: '+919876500001',
        city: 'Bengaluru',
      ),
      appointments: [
        AdminAppointment(
          id: 'appt-1',
          bookingReference: 'NK-BK-20261222-AABBCC',
          customerId: 'cust-1',
          customerName: 'Meera Nair',
          scheduledDate: '2026-12-26',
          timeSlot: 'Morning (10:00 AM - 12:30 PM)',
          propertyLocation: 'Indiranagar',
          address: '10 Palm Grove',
          propertyType: 'APARTMENT',
          homeStage: 'NEW_HOUSE',
          roomCount: 3,
          productInterests: const ['Curtains'],
          status: lastAppointmentStatus,
        ),
      ],
      quotationCount: 1,
      orderCount: 0,
    );
  }

  @override
  Future<AdminLead> updateLead(
    String id, {
    String? status,
    String? assignedToId,
    int? estimatedBudgetMinor,
    String? notes,
  }) async {
    if (status != null) lastLeadStatus = status;
    return AdminLead(
      id: id,
      customerId: 'cust-1',
      customerName: 'Meera Nair',
      source: 'WEBSITE_BOOKING',
      status: lastLeadStatus,
      notes: notes,
      createdAt: '2026-12-22T10:00:00.000Z',
    );
  }

  @override
  Future<PaginatedAdminList<AdminAppointment>> listAppointments({
    int page = 1,
    int limit = 50,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) async {
    return PaginatedAdminList<AdminAppointment>(
      items: [
        AdminAppointment(
          id: 'appt-1',
          bookingReference: 'NK-BK-20261222-AABBCC',
          customerId: 'cust-1',
          customerName: 'Meera Nair',
          scheduledDate: '2026-12-26',
          timeSlot: 'Morning (10:00 AM - 12:30 PM)',
          propertyLocation: 'Indiranagar',
          address: '10 Palm Grove',
          propertyType: 'APARTMENT',
          homeStage: 'NEW_HOUSE',
          roomCount: 3,
          productInterests: const ['Curtains'],
          status: lastAppointmentStatus,
        ),
      ],
      meta: const AdminPaginationMeta(page: 1, limit: 50, total: 1, totalPages: 1),
    );
  }

  @override
  Future<AdminAppointment> assignAppointment(String id, String assignedToId) async {
    lastAppointmentStatus = 'ASSIGNED';
    return (await listAppointments()).items.first;
  }

  @override
  Future<AdminAppointment> updateAppointmentStatus(
    String id, {
    required String status,
    String? scheduledDate,
    String? timeSlot,
    String? internalNotes,
  }) async {
    lastAppointmentStatus = status;
    return (await listAppointments()).items.first;
  }

  @override
  Future<PaginatedAdminList<AdminTeamMember>> listTeam({
    int page = 1,
    int limit = 50,
    String? role,
    bool? isActive,
  }) async {
    return const PaginatedAdminList<AdminTeamMember>(
      items: [
        AdminTeamMember(
          id: 'tm-1',
          fullName: 'Karthik Field Member',
          email: 'karthik@nikkoo.test',
          phone: '+919800000004',
          role: 'TEAM_MEMBER',
          isActive: true,
        ),
      ],
      meta: AdminPaginationMeta(page: 1, limit: 50, total: 1, totalPages: 1),
    );
  }

  @override
  Future<AdminTeamMember> createTeamMember({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    return AdminTeamMember(
      id: 'tm-new',
      fullName: fullName,
      email: email,
      phone: phone,
      role: role,
      isActive: true,
    );
  }

  @override
  Future<AdminTeamMember> updateTeamMember(
    String id, {
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
  }) async {
    return AdminTeamMember(
      id: id,
      fullName: fullName ?? 'Karthik Field Member',
      email: 'karthik@nikkoo.test',
      phone: phone ?? '+919800000004',
      role: role ?? 'TEAM_MEMBER',
      isActive: isActive ?? true,
    );
  }

  @override
  Future<TeamWorkload> getTeamWorkload(String id) async {
    final appts = await listAppointments();
    return TeamWorkload(
      member: (await listTeam()).items.first,
      appointments: appts.items,
    );
  }

  @override
  Future<PaginatedAdminList<AdminCustomer>> listCustomers({
    int page = 1,
    int limit = 50,
    String? search,
  }) async =>
      const PaginatedAdminList<AdminCustomer>(
        items: <AdminCustomer>[],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 0, totalPages: 1),
      );

  @override
  Future<AdminCustomer> updateCustomerPreferences(
    String customerId, {
    required bool whatsappOptIn,
    required bool emailOptIn,
    required String preferredChannel,
  }) async =>
      AdminCustomer(
        id: customerId,
        fullName: 'Meera Nair',
        phone: '+919876500001',
        whatsappOptIn: whatsappOptIn,
        emailOptIn: emailOptIn,
        preferredChannel: preferredChannel,
      );

  @override
  Future<PaginatedAdminList<AdminOrder>> listOrders({
    int page = 1,
    int limit = 25,
    String? status,
  }) async {
    return const PaginatedAdminList<AdminOrder>(
      items: [
        AdminOrder(
          id: 'ord-1',
          orderNumber: 'NK-O-2026-0001',
          customerId: 'cust-1',
          status: 'STITCHING',
          totalMinor: 4500000,
          paidMinor: 2000000,
        ),
      ],
      meta: AdminPaginationMeta(page: 1, limit: 25, total: 1, totalPages: 1),
    );
  }

  @override
  Future<AdminOrder> updateOrderStatus(
    String id, {
    required String status,
    String? installerId,
    String? installationDate,
    String? handoverReceivedBy,
    String? handoverNotes,
    String? notes,
  }) async {
    return AdminOrder(
      id: id,
      orderNumber: 'NK-O-2026-0001',
      customerId: 'cust-1',
      status: status,
      totalMinor: 4500000,
      paidMinor: 2000000,
    );
  }

  @override
  Future<List<AdminPaymentRecord>> listOrderPayments(String orderId) async =>
      const <AdminPaymentRecord>[];

  @override
  Future<AdminOrder> recordOrderPayment(
    String orderId, {
    required int amountMinor,
    required String method,
    String? reference,
    String? notes,
  }) async {
    return AdminOrder(
      id: orderId,
      orderNumber: 'NK-O-2026-0001',
      customerId: 'cust-1',
      status: 'STITCHING',
      totalMinor: 4500000,
      paidMinor: 2000000 + amountMinor,
    );
  }
}

void main() {
  Future<void> signInAtDesktop(
    WidgetTester tester, {
    required StaffRole role,
    required _FakeAdminRepository adminRepo,
  }) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_FakeAuthService(role)),
          adminRepositoryProvider.overrideWithValue(adminRepo),
          fieldVisitRepositoryProvider.overrideWithValue(_StubFieldRepo()),
        ],
        child: const NikkooApp(useGoogleFonts: false),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll to footer Admin Portal link and open /admin -> redirected to /admin/login
    final adminLink = find.text('Admin Portal');
    await tester.ensureVisible(adminLink);
    await tester.tap(adminLink);
    await tester.pumpAndSettle();

    expect(find.text('Staff & Admin Sign In'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'admin@nikkoo.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'StrongPass!2026');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
  }

  testWidgets('Super Admin sees all 8 KPIs and can manage Leads, Appointments, and Team',
      (tester) async {
    final repo = _FakeAdminRepository();
    await signInAtDesktop(tester, role: StaffRole.superAdmin, adminRepo: repo);

    expect(find.text('Nikkoo Business Dashboard'), findsOneWidget);
    expect(find.text('Total Leads'), findsOneWidget);
    expect(find.text('New Enquiries'), findsOneWidget);
    expect(find.text('Upcoming Appointments'), findsOneWidget);
    expect(find.text('Completed Visits'), findsOneWidget);
    expect(find.text('Pending Quotations'), findsOneWidget);
    expect(find.text('Approved Quotations'), findsOneWidget);
    expect(find.text('Active Orders'), findsOneWidget);
    expect(find.text('Pending Installations'), findsOneWidget);

    // Leads management + Customer History
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    expect(find.text('Lead Management'), findsOneWidget);
    await tester.tap(find.text('Meera Nair'));
    await tester.pumpAndSettle();
    expect(find.text('Customer History'), findsOneWidget);
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    // Appointments Calendar + Confirm
    await tester.tap(find.text('Appointments'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar View'), findsOneWidget);
    await tester.tap(find.text('NK-BK-20261222-AABBCC • Meera Nair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.lastAppointmentStatus, 'CONFIRMED');

    // Team Management + Workload
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    expect(find.text('Karthik Field Member'), findsOneWidget);
    await tester.tap(find.text('Assigned Work'));
    await tester.pumpAndSettle();
    expect(find.text('Karthik Field Member — Assigned Work'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  });

  testWidgets('Team Member sees scoped navigation without Leads, Orders, or Team tabs',
      (tester) async {
    final repo = _FakeAdminRepository();
    await signInAtDesktop(tester, role: StaffRole.teamMember, adminRepo: repo);

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Appointments'), findsOneWidget);
    expect(find.text('Leads'), findsNothing);
    expect(find.text('Orders'), findsNothing);
    expect(find.text('Team'), findsNothing);
    expect(AppRoutes.adminLeads, '/admin/leads');
  });
}

class _StubFieldRepo implements FieldVisitRepository {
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
      throw UnimplementedError();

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
      throw UnimplementedError();

  @override
  Future<void> deleteFabricSelection(String id) async {}

  @override
  Future<void> deleteMeasurement(String id) async {}

  @override
  Future<SiteVisitRecord?> findVisitByAppointment(String appointmentId) async => null;

  @override
  Future<AdminAppointment> getAppointment(String appointmentId) =>
      throw UnimplementedError();

  @override
  Future<FieldDashboardData> getDashboard() async {
    return const FieldDashboardData(
      todaysCount: 0,
      upcomingCount: 0,
      completedCount: 0,
      pendingUpdatesCount: 0,
      todaysAppointments: [],
      upcomingAppointments: [],
      completedAppointments: [],
      pendingVisitUpdates: [],
    );
  }

  @override
  Future<List<FabricSelectionRecord>> listFabricSelections(String visitId) async => [];

  @override
  Future<List<RoomMeasurementRecord>> listMeasurements(String visitId) async => [];

  @override
  Future<SiteVisitRecord> startVisit(String appointmentId) => throw UnimplementedError();

  @override
  Future<SiteVisitRecord> submitVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) =>
      throw UnimplementedError();

  @override
  Future<SiteVisitRecord> updateVisit(
    String visitId, {
    String? customerPreferences,
    String? budgetExpectation,
    String? summaryNotes,
  }) =>
      throw UnimplementedError();

  @override
  Future<SiteVisitRecord> uploadSitePhotos(String visitId, List<RoomPhotoDraft> photos) =>
      throw UnimplementedError();
}
