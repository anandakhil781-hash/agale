import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/core/seo/seo_metadata.dart';
import 'package:nikkoo_curtains/core/utils/app_logger.dart';
import 'package:nikkoo_curtains/features/booking/models/booking_models.dart';
import 'package:nikkoo_curtains/features/booking/services/booking_service.dart';
import 'package:nikkoo_curtains/features/booking/utils/booking_validators.dart';
import 'package:nikkoo_curtains/shared/services/analytics_service.dart';
import 'package:nikkoo_curtains/shared/services/external_link_service.dart';
import 'package:nikkoo_curtains/shared/widgets/nikkoo_nav_bar.dart';

class _RecordingAnalyticsService implements AnalyticsService {
  final List<({String eventType, String path, String? categorySlug})> events =
      <({String eventType, String path, String? categorySlug})>[];

  @override
  Future<void> trackEvent({
    required String eventType,
    required String path,
    String? categorySlug,
    Map<String, dynamic>? metadata,
  }) async {
    events.add((eventType: eventType, path: path, categorySlug: categorySlug));
  }

  @override
  Future<AnalyticsSummary> getSummary({int days = 30}) async {
    return const AnalyticsSummary(
      windowDays: 30,
      websiteVisits: 120,
      uniqueSessions: 85,
      categoryViews: 64,
      categoryBreakdown: [
        AnalyticsCategoryBreakdown(category: 'curtains', views: 34),
        AnalyticsCategoryBreakdown(category: 'roman-blinds', views: 18),
      ],
      whatsappClicks: 19,
      bookingFormStarts: 24,
      bookingSubmissions: 12,
      bookingConversionRatePercent: 50.0,
      visitToBookingRatePercent: 10.0,
    );
  }
}

class _StubExternalLinkService extends ExternalLinkService {
  _StubExternalLinkService(AnalyticsService analytics)
      : super(const AppLogger(enabled: false), analytics);
}

class _StubBookingService implements BookingService {
  @override
  Future<BookingConfirmation> lookupByReference(String reference) =>
      throw UnimplementedError();

  @override
  Future<BookingConfirmation> submitBooking(
    BookingRequestPayload payload, {
    required String idempotencyKey,
  }) async {
    return BookingConfirmation(
      bookingReference: 'NK-BK-20261222-TEST',
      status: 'REQUESTED',
      statusLabel: 'Request received',
      fullName: payload.fullName,
      maskedMobile: '+9198****3210',
      maskedWhatsapp: '+9198****3210',
      propertyLocation: payload.propertyLocation,
      dwellingType: payload.dwellingType.label,
      homeStage: payload.homeStage.label,
      roomCount: payload.roomCount,
      productInterests: payload.productInterests,
      preferredDate: payload.preferredDate,
      preferredTimeSlot: payload.preferredTimeSlot,
      roomPhotoCount: 0,
      preparedNotification: const PreparedNotificationInfo(
        channel: 'WHATSAPP',
        templateKey: 'booking_confirmation',
        status: 'PENDING',
        recipientPreview: '+9198****3210',
      ),
      createdAt: '2026-12-22T10:00:00Z',
    );
  }

  @override
  Future<List<String>> uploadRoomPhotos(List<RoomPhotoDraft> photos) async =>
      const <String>[];
}

void main() {
  test('SEO registry defines targeted Bengaluru metadata for core routes', () {
    final home = NikkooSeoRegistry.forPath('/');
    final curtains = NikkooSeoRegistry.forPath('/curtains');
    final roman = NikkooSeoRegistry.forPath('/roman-blinds');
    final wooden = NikkooSeoRegistry.forPath('/wooden-blinds');
    final booking = NikkooSeoRegistry.forPath('/book-consultation');

    expect(home.title, contains('Curtains in Bengaluru'));
    expect(curtains.description.toLowerCase(), contains('blackout curtains'));
    expect(roman.title, contains('Roman Blinds in Bengaluru'));
    expect(wooden.title, contains('Wooden Blinds in Bengaluru'));
    expect(booking.title, contains('Free Curtain Measurement'));
  });

  test('BookingValidators validates Indian mobile numbers accurately', () {
    expect(BookingValidators.validateIndianMobile('9876543210'), isNull);
    expect(BookingValidators.validateIndianMobile('+91 98765 43210'), isNull);
    expect(BookingValidators.validateIndianMobile('12345'), isNotNull);
  });

  testWidgets(
    'tracks page views, category views, WhatsApp clicks, booking starts/submissions and satisfies accessibility contrast guidelines',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final analytics = _RecordingAnalyticsService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsServiceProvider.overrideWithValue(analytics),
            externalLinkServiceProvider.overrideWithValue(
              _StubExternalLinkService(analytics),
            ),
            bookingServiceProvider.overrideWithValue(_StubBookingService()),
          ],
          child: const NikkooApp(useGoogleFonts: false),
        ),
      );
      await tester.pumpAndSettle();

      // Accessibility contrast & semantic audit on Homepage
      final semanticsHandle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semanticsHandle.dispose();

      // Home page view recorded
      expect(
        analytics.events.any(
          (e) => e.eventType == 'PAGE_VIEW' && e.path == '/',
        ),
        isTrue,
      );

      // Tap Curtains in nav -> tracks PAGE_VIEW + CATEGORY_VIEW
      await tester.tap(
        find.descendant(
          of: find.byType(NikkooNavBar),
          matching: find.text('Curtains'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        analytics.events.any(
          (e) =>
              e.eventType == 'CATEGORY_VIEW' && e.categorySlug == 'curtains',
        ),
        isTrue,
      );

      // Tap WhatsApp FAB -> tracks WHATSAPP_CLICK
      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();
      expect(
        analytics.events.any((e) => e.eventType == 'WHATSAPP_CLICK'),
        isTrue,
      );

      // Navigate to Booking page & trigger form start + form validation
      await tester.tap(
        find.descendant(
          of: find.byType(NikkooNavBar),
          matching: find.text('Free Consultation'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Ananya Sharma');
      await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
      await tester.enterText(find.byType(TextFormField).at(4), 'Indiranagar');
      await tester.enterText(
        find.byType(TextFormField).at(5),
        '12th Main Indiranagar Bengaluru',
      );
      await tester.pumpAndSettle();

      expect(
        analytics.events.any((e) => e.eventType == 'BOOKING_FORM_START'),
        isTrue,
      );

      final consentBox = find.text('Privacy & Consultation Consent *');
      await tester.ensureVisible(consentBox);
      await tester.tap(consentBox);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Submit Free Consultation Request');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('NK-BK-20261222-TEST'), findsOneWidget);
      expect(
        analytics.events.any((e) => e.eventType == 'BOOKING_SUBMISSION'),
        isTrue,
      );
    },
  );
}
