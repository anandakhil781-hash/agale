import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';
import 'package:nikkoo_curtains/features/booking/models/booking_models.dart';
import 'package:nikkoo_curtains/features/booking/services/booking_service.dart';
import 'package:nikkoo_curtains/features/booking/utils/booking_validators.dart';

class _FakeBookingService implements BookingService {
  BookingRequestPayload? lastPayload;
  String? lastIdempotencyKey;

  @override
  Future<List<String>> uploadRoomPhotos(List<RoomPhotoDraft> photos) async {
    return List<String>.generate(
      photos.length,
      (i) => 'upl_${'0'.padLeft(31, '0')}$i',
    );
  }

  @override
  Future<BookingConfirmation> submitBooking(
    BookingRequestPayload payload, {
    required String idempotencyKey,
  }) async {
    lastPayload = payload;
    lastIdempotencyKey = idempotencyKey;

    return BookingConfirmation(
      bookingReference: 'NK-BK-20261224-A1B2C3',
      status: 'REQUESTED',
      statusLabel: 'Request received — pending availability check',
      fullName: payload.fullName,
      maskedMobile: '+9198****3210',
      maskedWhatsapp: '+9198****3210',
      propertyLocation: payload.propertyLocation,
      dwellingType: payload.dwellingType.apiValue,
      homeStage: payload.homeStage.apiValue,
      roomCount: payload.roomCount,
      productInterests: payload.productInterests,
      preferredDate: payload.preferredDate,
      preferredTimeSlot: payload.preferredTimeSlot,
      approximateBudget: payload.approximateBudget,
      roomPhotoCount: payload.roomPhotoTokens.length,
      preparedNotification: const PreparedNotificationInfo(
        channel: 'WHATSAPP',
        templateKey: 'consultation_requested',
        status: 'PENDING',
        recipientPreview: '+9198****3210',
      ),
      createdAt: '2026-12-22T15:30:00.000Z',
    );
  }

  @override
  Future<BookingConfirmation> lookupByReference(String reference) async {
    return BookingConfirmation(
      bookingReference: reference,
      status: 'REQUESTED',
      statusLabel: 'Request received — pending availability check',
      fullName: 'Ananya Rao',
      maskedMobile: '+9198****3210',
      maskedWhatsapp: '+9198****3210',
      propertyLocation: 'Indiranagar, Bengaluru',
      dwellingType: 'APARTMENT',
      homeStage: 'NEW_HOUSE',
      roomCount: 3,
      productInterests: const ['Curtains'],
      preferredDate: '2026-12-24',
      preferredTimeSlot: 'Morning (10:00 AM - 12:30 PM)',
      roomPhotoCount: 0,
      preparedNotification: const PreparedNotificationInfo(
        channel: 'WHATSAPP',
        templateKey: 'consultation_requested',
        status: 'PENDING',
        recipientPreview: '+9198****3210',
      ),
      createdAt: '2026-12-22T15:30:00.000Z',
    );
  }
}

void main() {
  group('BookingValidators', () {
    test('validates and normalizes Indian mobile numbers', () {
      expect(BookingValidators.normalizeIndianMobile('9876543210'), '+919876543210');
      expect(BookingValidators.normalizeIndianMobile('+91 98765-43210'), '+919876543210');
      expect(BookingValidators.normalizeIndianMobile('09876543210'), '+919876543210');
      expect(BookingValidators.validateIndianMobile('5876543210'), isNotNull);
      expect(BookingValidators.validateIndianMobile('98765'), isNotNull);
      expect(BookingValidators.validateIndianMobile('9876543210'), isNull);
    });

    test('validates optional email', () {
      expect(BookingValidators.validateOptionalEmail(''), isNull);
      expect(BookingValidators.validateOptionalEmail('ananya@example.com'), isNull);
      expect(BookingValidators.validateOptionalEmail('bad-email'), isNotNull);
    });
  });

  testWidgets('Booking flow validates, submits to service, shows reference, and supports lookup',
      (tester) async {
    final fakeService = _FakeBookingService();

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingServiceProvider.overrideWithValue(fakeService),
        ],
        child: const NikkooApp(useGoogleFonts: false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Free Consultation').first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your home consultation and measurement appointment is completely free. Our team will visit your location, understand your requirements and help you choose the right products.',
      ),
      findsOneWidget,
    );

    // Fill personal & property fields
    await tester.enterText(find.byType(TextFormField).at(0), 'Ananya Rao');
    await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
    await tester.enterText(find.byType(TextFormField).at(4), 'Indiranagar, Bengaluru');
    await tester.enterText(
      find.byType(TextFormField).at(5),
      '12 Palm Grove, 100ft Road, Indiranagar',
    );

    // Select Villa and New house + extra product option
    final villaChip = find.widgetWithText(ChoiceChip, 'Villa');
    await tester.ensureVisible(villaChip);
    await tester.tap(villaChip);

    final newHouseChip = find.widgetWithText(ChoiceChip, 'New house');
    await tester.ensureVisible(newHouseChip);
    await tester.tap(newHouseChip);

    final romanChip = find.widgetWithText(FilterChip, 'Roman blinds');
    await tester.ensureVisible(romanChip);
    await tester.tap(romanChip);

    // Check consent
    final consentTile = find.text('Privacy & Consultation Consent *');
    await tester.ensureVisible(consentTile);
    await tester.tap(consentTile);
    await tester.pumpAndSettle();

    // Submit
    final submitBtn = find.text('Submit Free Consultation Request');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Appointment Request Received'), findsOneWidget);
    expect(find.text('NK-BK-20261224-A1B2C3'), findsOneWidget);
    expect(find.text('REQUEST RECEIVED — PENDING AVAILABILITY CHECK'), findsOneWidget);
    expect(fakeService.lastPayload?.dwellingType, DwellingTypeOption.villa);
    expect(fakeService.lastPayload?.homeStage, HomeStageOption.newHouse);
    expect(fakeService.lastIdempotencyKey, isNotEmpty);

    // Verify lookup card
    final lookupField = find.widgetWithText(TextFormField, '');
    await tester.ensureVisible(lookupField.last);
    await tester.enterText(lookupField.last, 'NK-BK-20261224-A1B2C3');
    final checkBtn = find.text('Check Status');
    await tester.ensureVisible(checkBtn);
    await tester.tap(checkBtn);
    await tester.pumpAndSettle();

    expect(find.text('NK-BK-20261224-A1B2C3'), findsAtLeastNWidgets(2));
  });

  test('RoomPhotoDraft holds bytes cleanly', () {
    final draft = RoomPhotoDraft(
      name: 'room.png',
      mimeType: 'image/png',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(draft.bytes.length, 3);
  });
}
