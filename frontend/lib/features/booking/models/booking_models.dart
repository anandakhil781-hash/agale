import 'dart:typed_data';

enum DwellingTypeOption {
  apartment('APARTMENT', 'Apartment'),
  independentHouse('INDEPENDENT_HOUSE', 'Independent house'),
  villa('VILLA', 'Villa');

  const DwellingTypeOption(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

enum HomeStageOption {
  newHouse('NEW_HOUSE', 'New house'),
  existingHouse('EXISTING_HOUSE', 'Existing house'),
  renovation('RENOVATION', 'Renovation');

  const HomeStageOption(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class RoomPhotoDraft {
  const RoomPhotoDraft({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

class BookingRequestPayload {
  const BookingRequestPayload({
    required this.fullName,
    required this.mobileNumber,
    required this.whatsappNumber,
    this.email,
    required this.propertyLocation,
    required this.completeAddress,
    required this.dwellingType,
    required this.homeStage,
    required this.roomCount,
    required this.productInterests,
    required this.preferredDate,
    required this.preferredTimeSlot,
    this.additionalComments,
    this.approximateBudget,
    this.designReferences,
    this.roomPhotoTokens = const <String>[],
    required this.consentAccepted,
  });

  final String fullName;
  final String mobileNumber;
  final String whatsappNumber;
  final String? email;
  final String propertyLocation;
  final String completeAddress;
  final DwellingTypeOption dwellingType;
  final HomeStageOption homeStage;
  final int roomCount;
  final List<String> productInterests;
  final String preferredDate;
  final String preferredTimeSlot;
  final String? additionalComments;
  final String? approximateBudget;
  final String? designReferences;
  final List<String> roomPhotoTokens;
  final bool consentAccepted;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fullName': fullName.trim(),
        'mobileNumber': mobileNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
        'propertyLocation': propertyLocation.trim(),
        'completeAddress': completeAddress.trim(),
        'dwellingType': dwellingType.apiValue,
        'homeStage': homeStage.apiValue,
        'roomCount': roomCount,
        'productInterests': productInterests,
        'preferredDate': preferredDate,
        'preferredTimeSlot': preferredTimeSlot,
        if (additionalComments != null && additionalComments!.trim().isNotEmpty)
          'additionalComments': additionalComments!.trim(),
        if (approximateBudget != null && approximateBudget!.trim().isNotEmpty)
          'approximateBudget': approximateBudget!.trim(),
        if (designReferences != null && designReferences!.trim().isNotEmpty)
          'designReferences': designReferences!.trim(),
        'roomPhotoTokens': roomPhotoTokens,
        'consentAccepted': consentAccepted,
      };
}

class PreparedNotificationInfo {
  const PreparedNotificationInfo({
    required this.channel,
    required this.templateKey,
    required this.status,
    required this.recipientPreview,
  });

  factory PreparedNotificationInfo.fromJson(Map<String, dynamic> json) {
    return PreparedNotificationInfo(
      channel: json['channel'] as String? ?? 'WHATSAPP',
      templateKey: json['templateKey'] as String? ?? 'consultation_requested',
      status: json['status'] as String? ?? 'PENDING',
      recipientPreview: json['recipientPreview'] as String? ?? '',
    );
  }

  final String channel;
  final String templateKey;
  final String status;
  final String recipientPreview;
}

class BookingConfirmation {
  const BookingConfirmation({
    required this.bookingReference,
    required this.status,
    required this.statusLabel,
    required this.fullName,
    required this.maskedMobile,
    required this.maskedWhatsapp,
    required this.propertyLocation,
    required this.dwellingType,
    required this.homeStage,
    required this.roomCount,
    required this.productInterests,
    required this.preferredDate,
    required this.preferredTimeSlot,
    this.approximateBudget,
    required this.roomPhotoCount,
    required this.preparedNotification,
    required this.createdAt,
  });

  factory BookingConfirmation.fromJson(Map<String, dynamic> json) {
    return BookingConfirmation(
      bookingReference: json['bookingReference'] as String? ?? '',
      status: json['status'] as String? ?? 'REQUESTED',
      statusLabel:
          json['statusLabel'] as String? ?? 'Request received — pending availability check',
      fullName: json['fullName'] as String? ?? '',
      maskedMobile: json['maskedMobile'] as String? ?? '',
      maskedWhatsapp: json['maskedWhatsapp'] as String? ?? '',
      propertyLocation: json['propertyLocation'] as String? ?? '',
      dwellingType: json['dwellingType'] as String? ?? '',
      homeStage: json['homeStage'] as String? ?? '',
      roomCount: (json['roomCount'] as num?)?.toInt() ?? 1,
      productInterests: (json['productInterests'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      preferredDate: json['preferredDate'] as String? ?? '',
      preferredTimeSlot: json['preferredTimeSlot'] as String? ?? '',
      approximateBudget: json['approximateBudget'] as String?,
      roomPhotoCount: (json['roomPhotoCount'] as num?)?.toInt() ?? 0,
      preparedNotification: PreparedNotificationInfo.fromJson(
        json['preparedNotification'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  final String bookingReference;
  final String status;
  final String statusLabel;
  final String fullName;
  final String maskedMobile;
  final String maskedWhatsapp;
  final String propertyLocation;
  final String dwellingType;
  final String homeStage;
  final int roomCount;
  final List<String> productInterests;
  final String preferredDate;
  final String preferredTimeSlot;
  final String? approximateBudget;
  final int roomPhotoCount;
  final PreparedNotificationInfo preparedNotification;
  final String createdAt;
}
