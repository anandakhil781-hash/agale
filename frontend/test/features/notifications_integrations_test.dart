import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/core/utils/app_logger.dart';
import 'package:nikkoo_curtains/features/admin/models/admin_models.dart';
import 'package:nikkoo_curtains/features/admin/notifications/models/notification_models.dart';
import 'package:nikkoo_curtains/features/admin/notifications/services/notification_repository.dart';
import 'package:nikkoo_curtains/features/admin/services/admin_repository.dart';
import 'package:nikkoo_curtains/features/auth/models/auth_models.dart';
import 'package:nikkoo_curtains/features/auth/services/auth_service.dart';
import 'package:nikkoo_curtains/shared/services/external_link_service.dart';

class _FakeAuthService implements AuthService {
  @override
  Future<AuthSession> login({required String email, required String password}) async {
    return const AuthSession(
      accessToken: 'fake-token',
      user: AuthUser(
        id: 'u-ops-1',
        fullName: 'Vikram Ops',
        email: 'ops@nikkoo.test',
        phone: '+919800000011',
        role: StaffRole.superAdmin,
      ),
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> refresh() => throw UnimplementedError();
}

class _FakeExternalLinks extends ExternalLinkService {
  _FakeExternalLinks() : super(const AppLogger(enabled: false));

  final List<String> opened = <String>[];

  @override
  Future<bool> openExternalUrl(String rawUrl) async {
    opened.add(rawUrl);
    return true;
  }
}

class _FakeNotificationRepo implements NotificationRepository {
  List<NotificationLogModel> logs = <NotificationLogModel>[
    const NotificationLogModel(
      id: 'ntf-1',
      customerId: 'cust-1',
      audience: 'CUSTOMER',
      channel: 'WHATSAPP',
      templateKey: 'booking_confirmation',
      recipient: '+919876500001',
      status: 'PENDING',
      renderedBody: 'Namaste Meera Nair! Consultation request received.',
      attempts: 0,
      createdAt: '2026-12-22T10:00:00Z',
    ),
    const NotificationLogModel(
      id: 'ntf-2',
      customerId: 'cust-2',
      audience: 'CUSTOMER',
      channel: 'WHATSAPP',
      templateKey: 'appointment_reminder',
      recipient: '+919876500002',
      status: 'SKIPPED_OPT_OUT',
      errorMessage: 'Customer has not opted in to WHATSAPP notifications',
      attempts: 0,
      createdAt: '2026-12-22T10:05:00Z',
    ),
  ];

  int sweeps = 0;

  @override
  Future<NotificationProviderStatus> getProviderStatus() async =>
      const NotificationProviderStatus(
        whatsappConfigured: false,
        whatsappProvider: 'WHATSAPP_CLOUD_API',
        emailConfigured: false,
        emailProvider: 'RESEND_EMAIL_API',
      );

  @override
  Future<List<NotificationTemplateModel>> listTemplates() async => const [
        NotificationTemplateModel(
          key: 'booking_confirmation',
          title: 'Booking Confirmation',
          audience: 'CUSTOMER',
          defaultChannel: 'WHATSAPP',
          whatsappTemplateName: 'nikkoo_booking_confirmation',
          emailSubject: 'Consultation Request Received',
        ),
        NotificationTemplateModel(
          key: 'internal_new_lead',
          title: 'Internal: New Lead',
          audience: 'INTERNAL',
          defaultChannel: 'WHATSAPP',
          whatsappTemplateName: 'nikkoo_internal_new_lead',
          emailSubject: '[Nikkoo Ops] New Lead',
        ),
      ];

  @override
  Future<PaginatedAdminList<NotificationLogModel>> listNotifications({
    int page = 1,
    int limit = 25,
    String? channel,
    String? audience,
    String? status,
  }) async {
    final filtered = logs.where((l) {
      if (channel != null && l.channel != channel) return false;
      if (audience != null && l.audience != audience) return false;
      if (status != null && l.status != status) return false;
      return true;
    }).toList();
    return PaginatedAdminList<NotificationLogModel>(
      items: filtered,
      meta: AdminPaginationMeta(
        page: 1,
        limit: limit,
        total: filtered.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<NotificationLogModel> dispatchById(String id) async {
    final idx = logs.indexWhere((l) => l.id == id);
    final old = logs[idx];
    final updated = NotificationLogModel(
      id: old.id,
      customerId: old.customerId,
      audience: old.audience,
      channel: old.channel,
      templateKey: old.templateKey,
      recipient: old.recipient,
      status: 'SENT',
      renderedBody: old.renderedBody,
      attempts: old.attempts + 1,
      createdAt: old.createdAt,
    );
    logs[idx] = updated;
    return updated;
  }

  @override
  Future<int> sweepReminders({int reminderWindowHours = 48}) async {
    sweeps += 1;
    return 2;
  }

  @override
  Future<({int processed, int sent, int failed})> retryDue() async =>
      (processed: 0, sent: 0, failed: 0);

  @override
  Future<AppointmentCalendarLinks> getAppointmentCalendarLinks(
    String appointmentId,
  ) async =>
      const AppointmentCalendarLinks(
        googleCalendarUrl: 'https://calendar.google.com/calendar/render?action=TEMPLATE',
        outlookCalendarUrl: 'https://outlook.live.com/calendar/0/deeplink/compose',
        icsPath: '/api/v1/appointments/appt-1/calendar.ics',
        icsUrl: 'http://localhost:4000/api/v1/appointments/appt-1/calendar.ics',
      );

  @override
  Future<CalendarFeedTokenInfo> generateCalendarFeedToken() async =>
      const CalendarFeedTokenInfo(
        token: 'feed-tok-123',
        feedPath: '/api/v1/integrations/calendar/feed/feed-tok-123.ics',
        feedUrl: 'http://localhost:4000/api/v1/integrations/calendar/feed/feed-tok-123.ics',
      );
}

class _FakeAdminRepo implements AdminRepository {
  @override
  Future<DashboardSummary> getDashboardSummary() async => const DashboardSummary(
        totalLeads: 1,
        newEnquiries: 1,
        upcomingAppointments: 1,
        completedVisits: 0,
        pendingQuotations: 0,
        approvedQuotations: 0,
        activeOrders: 0,
        pendingInstallations: 0,
      );

  @override
  Future<PaginatedAdminList<AdminAppointment>> listAppointments({
    int page = 1,
    int limit = 50,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) async =>
      const PaginatedAdminList<AdminAppointment>(
        items: [
          AdminAppointment(
            id: 'appt-1',
            bookingReference: 'NK-BK-20261225-ABC',
            customerId: 'cust-1',
            customerName: 'Meera Nair',
            scheduledDate: '2026-12-25',
            timeSlot: 'Morning (10:00 AM - 12:30 PM)',
            propertyLocation: 'Indiranagar',
            address: '10 Palm Grove',
            mapDirectionsUrl:
                'https://www.google.com/maps/search/?api=1&query=10%20Palm%20Grove',
            propertyType: 'APARTMENT',
            homeStage: 'NEW_HOUSE',
            roomCount: 3,
            productInterests: ['Curtains'],
            status: 'CONFIRMED',
          ),
        ],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 1, totalPages: 1),
      );

  @override
  Future<AdminAppointment> assignAppointment(String id, String assignedToId) =>
      throw UnimplementedError();

  @override
  Future<AdminLeadDetail> getLeadDetail(String id) => throw UnimplementedError();

  @override
  Future<PaginatedAdminList<AdminCustomer>> listCustomers({
    int page = 1,
    int limit = 50,
    String? search,
  }) async =>
      const PaginatedAdminList<AdminCustomer>(
        items: [],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 0, totalPages: 1),
      );

  @override
  Future<PaginatedAdminList<AdminLead>> listLeads({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    String? sortBy,
    String sortOrder = 'desc',
  }) async =>
      const PaginatedAdminList<AdminLead>(
        items: [],
        meta: AdminPaginationMeta(page: 1, limit: 20, total: 0, totalPages: 1),
      );

  @override
  Future<PaginatedAdminList<AdminOrder>> listOrders({
    int page = 1,
    int limit = 25,
    String? status,
  }) async =>
      const PaginatedAdminList<AdminOrder>(
        items: [],
        meta: AdminPaginationMeta(page: 1, limit: 25, total: 0, totalPages: 1),
      );

  @override
  Future<List<AdminPaymentRecord>> listOrderPayments(String orderId) async =>
      const [];

  @override
  Future<PaginatedAdminList<AdminTeamMember>> listTeam({
    int page = 1,
    int limit = 50,
    String? role,
    bool? isActive,
  }) async =>
      const PaginatedAdminList<AdminTeamMember>(
        items: [],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 0, totalPages: 1),
      );

  @override
  Future<AdminOrder> recordOrderPayment(
    String orderId, {
    required int amountMinor,
    required String method,
    String? reference,
    String? notes,
  }) =>
      throw UnimplementedError();

  @override
  Future<AdminAppointment> updateAppointmentStatus(
    String id, {
    required String status,
    String? scheduledDate,
    String? timeSlot,
    String? internalNotes,
  }) =>
      throw UnimplementedError();

  @override
  Future<AdminCustomer> updateCustomerPreferences(
    String customerId, {
    required bool whatsappOptIn,
    required bool emailOptIn,
    required String preferredChannel,
  }) =>
      throw UnimplementedError();

  @override
  Future<AdminLead> updateLead(
    String id, {
    String? status,
    String? assignedToId,
    int? estimatedBudgetMinor,
    String? notes,
  }) =>
      throw UnimplementedError();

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
      throw UnimplementedError();

  @override
  Future<AdminTeamMember> createTeamMember({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) =>
      throw UnimplementedError();

  @override
  Future<TeamWorkload> getTeamWorkload(String id) => throw UnimplementedError();

  @override
  Future<AdminTeamMember> updateTeamMember(
    String id, {
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
  }) =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
    'displays notifications hub, provider status, templates, calendar feed token, and appointment calendar/map shortcuts',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final notifRepo = _FakeNotificationRepo();
      final links = _FakeExternalLinks();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(_FakeAuthService()),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepo()),
            notificationRepositoryProvider.overrideWithValue(notifRepo),
            externalLinkServiceProvider.overrideWithValue(links),
          ],
          child: const NikkooApp(useGoogleFonts: false),
        ),
      );
      await tester.pumpAndSettle();

      final adminLink = find.text('Admin Portal');
      await tester.ensureVisible(adminLink);
      await tester.tap(adminLink);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'ops@nikkoo.test');
      await tester.enterText(find.byType(TextFormField).at(1), 'StrongPass!2026');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Open Notifications Hub
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('Notifications & Integrations'), findsOneWidget);
      expect(find.text('booking_confirmation'), findsOneWidget);
      expect(find.text('SKIPPED_OPT_OUT'), findsWidgets);

      // Generate authorised Calendar Feed URL
      await tester.tap(find.text('Generate Calendar .ics Feed'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('/api/v1/integrations/calendar/feed/feed-tok-123.ics'),
        findsOneWidget,
      );

      // Toggle template catalog view
      await tester.tap(find.text('View 16 Templates'));
      await tester.pumpAndSettle();
      expect(find.text('Approved Notification Templates (2)'), findsOneWidget);
      expect(find.text('Internal: New Lead'), findsOneWidget);

      // Open Appointments -> verify Map Directions & Add to Calendar
      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('NK-BK-20261225-ABC'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Map Directions'));
      await tester.pumpAndSettle();
      expect(links.opened.last, contains('google.com/maps/search'));

      await tester.tap(find.text('Add to Calendar'));
      await tester.pumpAndSettle();
      expect(links.opened.last, contains('calendar.google.com/calendar/render'));
    },
  );
}
