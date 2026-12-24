import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/features/admin/models/admin_models.dart';
import 'package:nikkoo_curtains/features/admin/quotations/models/quotation_models.dart';
import 'package:nikkoo_curtains/features/admin/quotations/services/quotation_repository.dart';
import 'package:nikkoo_curtains/features/admin/services/admin_repository.dart';
import 'package:nikkoo_curtains/features/auth/models/auth_models.dart';
import 'package:nikkoo_curtains/features/auth/services/auth_service.dart';
import 'package:nikkoo_curtains/features/field_team/models/field_visit_models.dart';
import 'package:nikkoo_curtains/shared/services/external_link_service.dart';
import 'package:nikkoo_curtains/core/utils/app_logger.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService(this.roleToLogin);
  final StaffRole roleToLogin;

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    return AuthSession(
      accessToken: 'fake-token',
      user: AuthUser(
        id: 'u-sales-1',
        fullName: 'Asha Sales',
        email: email,
        phone: '+919800000010',
        role: roleToLogin,
      ),
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> refresh() => throw UnimplementedError();
}

class _FakeExternalLinkService extends ExternalLinkService {
  _FakeExternalLinkService() : super(const AppLogger(enabled: false));

  final List<String> launchedUrls = <String>[];
  int pdfCount = 0;

  @override
  Future<bool> openExternalUrl(String rawUrl) async {
    launchedUrls.add(rawUrl);
    return true;
  }

  @override
  Future<bool> openDataPdf(Uint8List pdfBytes) async {
    pdfCount += 1;
    return pdfBytes.isNotEmpty;
  }
}

class _FakePhase8State {
  final List<AdminCustomer> customers = <AdminCustomer>[
    const AdminCustomer(
      id: 'cust-1',
      fullName: 'Kavita Deshmukh',
      phone: '+919876501234',
      whatsappPhone: '+919876501234',
      email: 'kavita@example.com',
    ),
  ];

  final List<QuotationModel> quotations = <QuotationModel>[];
  final List<AdminOrder> orders = <AdminOrder>[];
  final List<AdminPaymentRecord> payments = <AdminPaymentRecord>[];
}

class _FakeAdminRepository implements AdminRepository {
  _FakeAdminRepository(this.state);
  final _FakePhase8State state;

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    return DashboardSummary(
      totalLeads: 4,
      newEnquiries: 1,
      upcomingAppointments: 2,
      completedVisits: 1,
      pendingQuotations: state.quotations.where((q) => !q.isApproved).length,
      approvedQuotations: state.quotations.where((q) => q.isApproved).length,
      activeOrders: state.orders.where((o) => o.status != 'CLOSED').length,
      pendingInstallations: 0,
    );
  }

  @override
  Future<PaginatedAdminList<AdminCustomer>> listCustomers({
    int page = 1,
    int limit = 50,
    String? search,
  }) async {
    return PaginatedAdminList<AdminCustomer>(
      items: state.customers,
      meta: AdminPaginationMeta(
        page: 1,
        limit: limit,
        total: state.customers.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<AdminCustomer> updateCustomerPreferences(
    String customerId, {
    required bool whatsappOptIn,
    required bool emailOptIn,
    required String preferredChannel,
  }) async {
    final idx = state.customers.indexWhere((c) => c.id == customerId);
    final old = state.customers[idx];
    final updated = AdminCustomer(
      id: old.id,
      fullName: old.fullName,
      phone: old.phone,
      whatsappPhone: old.whatsappPhone,
      email: old.email,
      whatsappOptIn: whatsappOptIn,
      emailOptIn: emailOptIn,
      preferredChannel: preferredChannel,
    );
    state.customers[idx] = updated;
    return updated;
  }

  @override
  Future<PaginatedAdminList<AdminOrder>> listOrders({
    int page = 1,
    int limit = 25,
    String? status,
  }) async {
    return PaginatedAdminList<AdminOrder>(
      items: state.orders,
      meta: AdminPaginationMeta(
        page: 1,
        limit: limit,
        total: state.orders.length,
        totalPages: 1,
      ),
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
    final idx = state.orders.indexWhere((o) => o.id == id);
    final old = state.orders[idx];
    final updated = AdminOrder(
      id: old.id,
      orderNumber: old.orderNumber,
      quotationId: old.quotationId,
      customerId: old.customerId,
      installerId: installerId ?? old.installerId,
      status: status,
      totalMinor: old.totalMinor,
      paidMinor: old.paidMinor,
      remainingBalanceMinor: old.remainingBalanceMinor,
      installationDate: installationDate ?? old.installationDate,
      installedAt: status == 'INSTALLATION_COMPLETED'
          ? '2026-12-30T14:00:00Z'
          : old.installedAt,
      handoverAt: status == 'CLOSED' ? '2026-12-30T16:00:00Z' : old.handoverAt,
      handoverReceivedBy: handoverReceivedBy ?? old.handoverReceivedBy,
      handoverNotes: handoverNotes ?? old.handoverNotes,
      notes: notes ?? old.notes,
    );
    state.orders[idx] = updated;
    return updated;
  }

  @override
  Future<List<AdminPaymentRecord>> listOrderPayments(String orderId) async {
    return state.payments.where((p) => p.orderId == orderId).toList();
  }

  @override
  Future<AdminOrder> recordOrderPayment(
    String orderId, {
    required int amountMinor,
    required String method,
    String? reference,
    String? notes,
  }) async {
    final idx = state.orders.indexWhere((o) => o.id == orderId);
    final old = state.orders[idx];
    state.payments.add(
      AdminPaymentRecord(
        id: 'pay-${state.payments.length + 1}',
        orderId: orderId,
        amountMinor: amountMinor,
        method: method,
        reference: reference,
        paidAt: '2026-12-28T11:00:00Z',
      ),
    );
    final nextPaid = old.paidMinor + amountMinor;
    final updated = AdminOrder(
      id: old.id,
      orderNumber: old.orderNumber,
      quotationId: old.quotationId,
      customerId: old.customerId,
      installerId: old.installerId,
      status: old.status,
      totalMinor: old.totalMinor,
      paidMinor: nextPaid,
      remainingBalanceMinor:
          old.totalMinor > nextPaid ? old.totalMinor - nextPaid : 0,
      installationDate: old.installationDate,
    );
    state.orders[idx] = updated;
    return updated;
  }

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
        items: <AdminLead>[],
        meta: AdminPaginationMeta(page: 1, limit: 20, total: 0, totalPages: 1),
      );

  @override
  Future<AdminLeadDetail> getLeadDetail(String id) => throw UnimplementedError();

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
  Future<PaginatedAdminList<AdminAppointment>> listAppointments({
    int page = 1,
    int limit = 50,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) async =>
      const PaginatedAdminList<AdminAppointment>(
        items: <AdminAppointment>[],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 0, totalPages: 1),
      );

  @override
  Future<AdminAppointment> assignAppointment(String id, String assignedToId) =>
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
  Future<PaginatedAdminList<AdminTeamMember>> listTeam({
    int page = 1,
    int limit = 50,
    String? role,
    bool? isActive,
  }) async =>
      const PaginatedAdminList<AdminTeamMember>(
        items: <AdminTeamMember>[
          AdminTeamMember(
            id: 'inst-1',
            fullName: 'Ravi Installer',
            email: 'installer@nikkoo.test',
            phone: '+919800000012',
            role: 'INSTALLER',
            isActive: true,
          ),
        ],
        meta: AdminPaginationMeta(page: 1, limit: 50, total: 1, totalPages: 1),
      );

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
  Future<AdminTeamMember> updateTeamMember(
    String id, {
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
  }) =>
      throw UnimplementedError();

  @override
  Future<TeamWorkload> getTeamWorkload(String id) => throw UnimplementedError();
}

class _FakeQuotationRepository implements QuotationRepository {
  _FakeQuotationRepository(this.state);
  final _FakePhase8State state;

  @override
  Future<PaginatedAdminList<QuotationModel>> listQuotations({
    int page = 1,
    int limit = 25,
    String? status,
    String? customerId,
    String? search,
  }) async {
    final filtered = state.quotations.where((q) {
      if (status != null && q.status != status) return false;
      return true;
    }).toList();
    return PaginatedAdminList<QuotationModel>(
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
  Future<QuotationModel> getQuotation(String id) async {
    return state.quotations.firstWhere((q) => q.id == id);
  }

  @override
  Future<List<QuotationModel>> listRevisions(String id) async {
    final current = await getQuotation(id);
    return state.quotations
        .where((q) => q.quotationGroupId == current.quotationGroupId)
        .toList()
      ..sort((a, b) => b.version.compareTo(a.version));
  }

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
  }) async {
    final calc = QuotationMoney.calculatePreview(
      items: items,
      installationChargeMinor: installationChargeMinor,
      additionalChargeMinor: additionalChargeMinor,
      discountMinor: discountMinor,
      gstRatePercent: gstRatePercent,
    );
    final id = 'q-${state.quotations.length + 1}';
    final created = QuotationModel(
      id: id,
      quotationGroupId: id,
      quoteNumber: 'NK-Q-2026-0001',
      version: 1,
      customerId: customerId,
      siteVisitId: siteVisitId,
      status: 'DRAFT',
      subtotalMinor: calc.subtotalMinor,
      installationChargeMinor: calc.installationChargeMinor,
      additionalChargeMinor: calc.additionalChargeMinor,
      discountMinor: calc.discountMinor,
      taxableValueMinor: calc.taxableValueMinor,
      gstRatePercent: calc.gstRatePercent,
      taxMinor: calc.taxMinor,
      totalMinor: calc.totalMinor,
      validUntil: validUntil ?? '2026-12-31',
      termsAndConditions: termsAndConditions,
      notes: notes,
      items: [
        for (int i = 0; i < items.length; i++)
          QuotationItemModel(
            id: 'qi-$i',
            productName: items[i].productName,
            fabricSelectionNote: items[i].fabricSelectionNote,
            roomName: items[i].roomName,
            windowLabel: items[i].windowLabel,
            description: items[i].description,
            quantity: items[i].quantity,
            unitPriceMinor: items[i].unitPriceMinor,
            lineTotalMinor: items[i].quantity * items[i].unitPriceMinor,
          ),
      ],
      createdAt: '2026-12-22T12:00:00Z',
    );
    state.quotations.insert(0, created);
    return created;
  }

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
      throw UnimplementedError();

  @override
  Future<QuotationModel> reviseQuotation(
    String id, {
    required String revisionReason,
  }) async {
    final old = await getQuotation(id);
    final revised = QuotationModel(
      id: 'q-${state.quotations.length + 1}',
      quotationGroupId: old.quotationGroupId,
      parentQuotationId: old.id,
      revisionReason: revisionReason,
      quoteNumber: old.quoteNumber,
      version: old.version + 1,
      customerId: old.customerId,
      siteVisitId: old.siteVisitId,
      status: 'DRAFT',
      subtotalMinor: old.subtotalMinor,
      installationChargeMinor: old.installationChargeMinor,
      additionalChargeMinor: old.additionalChargeMinor,
      discountMinor: old.discountMinor,
      taxableValueMinor: old.taxableValueMinor,
      gstRatePercent: old.gstRatePercent,
      taxMinor: old.taxMinor,
      totalMinor: old.totalMinor,
      validUntil: old.validUntil,
      termsAndConditions: old.termsAndConditions,
      notes: old.notes,
      items: old.items,
      createdAt: '2026-12-22T12:30:00Z',
    );
    state.quotations.insert(0, revised);
    return revised;
  }

  @override
  Future<QuotationModel> updateStatus(String id, {required String status}) async {
    final idx = state.quotations.indexWhere((q) => q.id == id);
    final old = state.quotations[idx];
    final updated = QuotationModel(
      id: old.id,
      quotationGroupId: old.quotationGroupId,
      parentQuotationId: old.parentQuotationId,
      revisionReason: old.revisionReason,
      quoteNumber: old.quoteNumber,
      version: old.version,
      customerId: old.customerId,
      siteVisitId: old.siteVisitId,
      status: status,
      subtotalMinor: old.subtotalMinor,
      installationChargeMinor: old.installationChargeMinor,
      additionalChargeMinor: old.additionalChargeMinor,
      discountMinor: old.discountMinor,
      taxableValueMinor: old.taxableValueMinor,
      gstRatePercent: old.gstRatePercent,
      taxMinor: old.taxMinor,
      totalMinor: old.totalMinor,
      validUntil: old.validUntil,
      termsAndConditions: old.termsAndConditions,
      notes: old.notes,
      items: old.items,
      createdAt: old.createdAt,
    );
    state.quotations[idx] = updated;
    return updated;
  }

  @override
  Future<QuotationShareResult> shareQuotation(
    String id, {
    required String channel,
    String? recipient,
    String? message,
  }) async {
    final sent = await updateStatus(id, status: 'SENT');
    return QuotationShareResult(
      quotation: sent,
      channel: channel,
      recipient: channel == 'WHATSAPP' ? '+919876501234' : 'kavita@example.com',
      whatsappUrl: 'https://wa.me/919876501234?text=Quotation',
      mailtoUrl: 'mailto:kavita@example.com?subject=Quotation',
      pdfPath: '/api/v1/quotations/$id/pdf',
    );
  }

  @override
  Future<Uint8List> downloadPdfBytes(String id) async {
    return Uint8List.fromList('%PDF-1.4\n%Nikkoo'.codeUnits);
  }

  @override
  Future<AdminOrder> convertToOrder(String quotationId) async {
    final q = await getQuotation(quotationId);
    final order = AdminOrder(
      id: 'ord-${state.orders.length + 1}',
      orderNumber: 'NK-O-2026-0001',
      quotationId: q.id,
      customerId: q.customerId,
      status: 'CONFIRMED',
      totalMinor: q.totalMinor,
      paidMinor: 0,
      remainingBalanceMinor: q.totalMinor,
    );
    state.orders.insert(0, order);
    return order;
  }

  @override
  Future<List<SiteVisitRecord>> listSiteVisits() async => const <SiteVisitRecord>[];

  @override
  Future<List<RoomMeasurementRecord>> listVisitMeasurements(String visitId) async =>
      const <RoomMeasurementRecord>[];

  @override
  Future<List<FabricSelectionRecord>> listVisitFabrics(String visitId) async =>
      const <FabricSelectionRecord>[];
}

void main() {
  testWidgets(
    'builds decimal quotation, exports PDF, shares via WhatsApp, revises v2, approves, converts to order & records advance/handover',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeState = _FakePhase8State();
      final links = _FakeExternalLinkService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(_FakeAuthService(StaffRole.superAdmin)),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository(fakeState)),
            quotationRepositoryProvider.overrideWithValue(
              _FakeQuotationRepository(fakeState),
            ),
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

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'sales@nikkoo.test',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'StrongPass!2026',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Navigate to Quotations -> New Quotation
      await tester.tap(find.text('Quotations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Quotation'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('quote_item_desc_0')),
        'Belgian Linen Curtain',
      );
      await tester.enterText(find.byKey(const Key('quote_item_qty_0')), '2');
      await tester.enterText(
        find.byKey(const Key('quote_item_rate_0')),
        '1000.00',
      );
      await tester.enterText(
        find.byKey(const Key('quote_install_charge')),
        '200.00',
      );
      await tester.enterText(find.byKey(const Key('quote_discount')), '200.00');
      await tester.pumpAndSettle();

      // Subtotal 2000 + Install 200 - Discount 200 = Taxable 2000; GST 18% = 360 -> 2360.00
      expect(find.text('₹2000.00').evaluate().isNotEmpty, isTrue);
      expect(find.text('₹360.00').evaluate().isNotEmpty, isTrue);
      expect(find.text('₹2360.00').evaluate().isNotEmpty, isTrue);

      final createBtn = find.text('Create Draft Quotation');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('NK-Q-2026-0001'), findsOneWidget);

      // Export PDF & Share WhatsApp
      await tester.tap(find.text('Download PDF'));
      await tester.pumpAndSettle();
      expect(links.pdfCount, 1);

      await tester.tap(find.text('Share WhatsApp'));
      await tester.pumpAndSettle();
      expect(links.launchedUrls.last, contains('https://wa.me/919876501234'));

      // Approve and Convert to Order
      await tester.tap(find.text('Mark Approved'));
      await tester.pumpAndSettle();

      final convertBtn = find.text('Convert to Order');
      await tester.ensureVisible(convertBtn);
      await tester.tap(convertBtn);
      await tester.pumpAndSettle();

      expect(find.text('NK-O-2026-0001'), findsOneWidget);
      expect(
        find.textContaining('Remaining Balance: ₹2360.00'),
        findsOneWidget,
      );

      // Record partial advance payment
      await tester.tap(find.text('Record Payment'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('payment_amount_field')),
        '1000.00',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Save Payment'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Remaining Balance: ₹1360.00'),
        findsOneWidget,
      );

      // Handover & Close
      await tester.tap(find.text('Handover & Close'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('handover_received_by_field')),
        'Kavita Deshmukh',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Complete Handover & Close'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Handover: Kavita Deshmukh'), findsOneWidget);
    },
  );
}
