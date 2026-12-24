import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/services/analytics_service.dart';
import '../models/booking_models.dart';
import '../services/booking_service.dart';

enum BookingStepStatus {
  idle,
  uploadingPhotos,
  submitting,
  confirmed,
  error,
}

class BookingSubmissionState {
  const BookingSubmissionState({
    this.status = BookingStepStatus.idle,
    required this.idempotencyKey,
    this.photos = const <RoomPhotoDraft>[],
    this.confirmation,
    this.errorMessage,
  });

  final BookingStepStatus status;
  final String idempotencyKey;
  final List<RoomPhotoDraft> photos;
  final BookingConfirmation? confirmation;
  final String? errorMessage;

  bool get isBusy =>
      status == BookingStepStatus.uploadingPhotos ||
      status == BookingStepStatus.submitting;

  BookingSubmissionState copyWith({
    BookingStepStatus? status,
    String? idempotencyKey,
    List<RoomPhotoDraft>? photos,
    BookingConfirmation? confirmation,
    String? errorMessage,
    bool clearError = false,
    bool clearConfirmation = false,
  }) {
    return BookingSubmissionState(
      status: status ?? this.status,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      photos: photos ?? this.photos,
      confirmation:
          clearConfirmation ? null : (confirmation ?? this.confirmation),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

String _generateIdempotencyKey() {
  final rng = Random.secure();
  final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

class BookingController extends Notifier<BookingSubmissionState> {
  @override
  BookingSubmissionState build() {
    return BookingSubmissionState(idempotencyKey: _generateIdempotencyKey());
  }

  void addPhotos(List<RoomPhotoDraft> additions) {
    final merged = <RoomPhotoDraft>[...state.photos, ...additions].take(5).toList();
    state = state.copyWith(photos: merged, clearError: true);
  }

  void removePhotoAt(int index) {
    if (index < 0 || index >= state.photos.length) return;
    final next = <RoomPhotoDraft>[...state.photos]..removeAt(index);
    state = state.copyWith(photos: next);
  }

  Future<void> submit(BookingRequestPayload draftPayload) async {
    if (state.isBusy) return;

    final service = ref.read(bookingServiceProvider);
    state = state.copyWith(
      status: state.photos.isNotEmpty
          ? BookingStepStatus.uploadingPhotos
          : BookingStepStatus.submitting,
      clearError: true,
    );

    try {
      var tokens = const <String>[];
      if (state.photos.isNotEmpty) {
        tokens = await service.uploadRoomPhotos(state.photos);
        state = state.copyWith(status: BookingStepStatus.submitting);
      }

      final payloadWithTokens = BookingRequestPayload(
        fullName: draftPayload.fullName,
        mobileNumber: draftPayload.mobileNumber,
        whatsappNumber: draftPayload.whatsappNumber,
        email: draftPayload.email,
        propertyLocation: draftPayload.propertyLocation,
        completeAddress: draftPayload.completeAddress,
        dwellingType: draftPayload.dwellingType,
        homeStage: draftPayload.homeStage,
        roomCount: draftPayload.roomCount,
        productInterests: draftPayload.productInterests,
        preferredDate: draftPayload.preferredDate,
        preferredTimeSlot: draftPayload.preferredTimeSlot,
        additionalComments: draftPayload.additionalComments,
        approximateBudget: draftPayload.approximateBudget,
        designReferences: draftPayload.designReferences,
        roomPhotoTokens: tokens,
        consentAccepted: draftPayload.consentAccepted,
      );

      final confirmation = await service.submitBooking(
        payloadWithTokens,
        idempotencyKey: state.idempotencyKey,
      );

      ref.read(analyticsServiceProvider).trackEvent(
        eventType: 'BOOKING_SUBMISSION',
        path: '/book-consultation',
        metadata: <String, dynamic>{
          'roomCount': draftPayload.roomCount,
          'productCount': draftPayload.productInterests.length,
        },
      );

      state = state.copyWith(
        status: BookingStepStatus.confirmed,
        confirmation: confirmation,
        clearError: true,
      );
    } catch (err) {
      state = state.copyWith(
        status: BookingStepStatus.error,
        errorMessage: err is AppException ? err.message : err.toString(),
      );
    }
  }

  void reset() {
    state = BookingSubmissionState(
      idempotencyKey: _generateIdempotencyKey(),
    );
  }
}

final bookingControllerProvider =
    NotifierProvider<BookingController, BookingSubmissionState>(
  BookingController.new,
);
