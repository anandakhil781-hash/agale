/// Quotation & line-item models plus exact minor-unit decimal helpers.
class QuotationItemModel {
  const QuotationItemModel({
    required this.id,
    this.measurementId,
    this.productVariantId,
    this.productName,
    this.fabricSelectionNote,
    this.roomName,
    this.windowLabel,
    required this.description,
    required this.quantity,
    this.widthMm,
    this.heightMm,
    required this.unitPriceMinor,
    required this.lineTotalMinor,
  });

  factory QuotationItemModel.fromJson(Map<String, dynamic> json) {
    return QuotationItemModel(
      id: json['id'] as String? ?? '',
      measurementId: json['measurementId'] as String?,
      productVariantId: json['productVariantId'] as String?,
      productName: json['productName'] as String?,
      fabricSelectionNote: json['fabricSelectionNote'] as String?,
      roomName: json['roomName'] as String?,
      windowLabel: json['windowLabel'] as String?,
      description: json['description'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      widthMm: (json['widthMm'] as num?)?.toInt(),
      heightMm: (json['heightMm'] as num?)?.toInt(),
      unitPriceMinor: (json['unitPriceMinor'] as num?)?.toInt() ?? 0,
      lineTotalMinor: (json['lineTotalMinor'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String? measurementId;
  final String? productVariantId;
  final String? productName;
  final String? fabricSelectionNote;
  final String? roomName;
  final String? windowLabel;
  final String description;
  final int quantity;
  final int? widthMm;
  final int? heightMm;
  final int unitPriceMinor;
  final int lineTotalMinor;
}

class QuotationModel {
  const QuotationModel({
    required this.id,
    required this.quotationGroupId,
    this.parentQuotationId,
    this.revisionReason,
    required this.quoteNumber,
    required this.version,
    required this.customerId,
    this.siteVisitId,
    required this.status,
    required this.subtotalMinor,
    required this.installationChargeMinor,
    required this.additionalChargeMinor,
    required this.discountMinor,
    required this.taxableValueMinor,
    required this.gstRatePercent,
    required this.taxMinor,
    required this.totalMinor,
    this.validUntil,
    this.termsAndConditions,
    this.sharedAt,
    this.sharedChannel,
    this.notes,
    required this.items,
    required this.createdAt,
  });

  factory QuotationModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
    final subtotal = (json['subtotalMinor'] as num?)?.toInt() ?? 0;
    final discount = (json['discountMinor'] as num?)?.toInt() ?? 0;
    final install = (json['installationChargeMinor'] as num?)?.toInt() ?? 0;
    final additional = (json['additionalChargeMinor'] as num?)?.toInt() ?? 0;
    final taxable = (json['taxableValueMinor'] as num?)?.toInt() ??
        (subtotal + install + additional - discount);
    return QuotationModel(
      id: json['id'] as String? ?? '',
      quotationGroupId:
          json['quotationGroupId'] as String? ?? json['id'] as String? ?? '',
      parentQuotationId: json['parentQuotationId'] as String?,
      revisionReason: json['revisionReason'] as String?,
      quoteNumber: json['quoteNumber'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      customerId: json['customerId'] as String? ?? '',
      siteVisitId: json['siteVisitId'] as String?,
      status: json['status'] as String? ?? 'DRAFT',
      subtotalMinor: subtotal,
      installationChargeMinor: install,
      additionalChargeMinor: additional,
      discountMinor: discount,
      taxableValueMinor: taxable,
      gstRatePercent: (json['gstRatePercent'] as num?)?.toDouble() ?? 18,
      taxMinor: (json['taxMinor'] as num?)?.toInt() ?? 0,
      totalMinor: (json['totalMinor'] as num?)?.toInt() ?? 0,
      validUntil: json['validUntil'] as String?,
      termsAndConditions: json['termsAndConditions'] as String?,
      sharedAt: json['sharedAt'] as String?,
      sharedChannel: json['sharedChannel'] as String?,
      notes: json['notes'] as String?,
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(QuotationItemModel.fromJson)
          .toList(),
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  final String id;
  final String quotationGroupId;
  final String? parentQuotationId;
  final String? revisionReason;
  final String quoteNumber;
  final int version;
  final String customerId;
  final String? siteVisitId;
  final String status;
  final int subtotalMinor;
  final int installationChargeMinor;
  final int additionalChargeMinor;
  final int discountMinor;
  final int taxableValueMinor;
  final double gstRatePercent;
  final int taxMinor;
  final int totalMinor;
  final String? validUntil;
  final String? termsAndConditions;
  final String? sharedAt;
  final String? sharedChannel;
  final String? notes;
  final List<QuotationItemModel> items;
  final String createdAt;

  bool get isDraft => status == 'DRAFT';
  bool get isApproved => status == 'APPROVED';
  bool get isIssued =>
      status == 'SENT' ||
      status == 'VIEWED' ||
      status == 'APPROVED' ||
      status == 'REJECTED';
}

class QuotationShareResult {
  const QuotationShareResult({
    required this.quotation,
    required this.channel,
    required this.recipient,
    required this.whatsappUrl,
    required this.mailtoUrl,
    required this.pdfPath,
  });

  factory QuotationShareResult.fromJson(Map<String, dynamic> json) {
    return QuotationShareResult(
      quotation: QuotationModel.fromJson(
        json['quotation'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      channel: json['channel'] as String? ?? 'WHATSAPP',
      recipient: json['recipient'] as String? ?? '',
      whatsappUrl: json['whatsappUrl'] as String? ?? '',
      mailtoUrl: json['mailtoUrl'] as String? ?? '',
      pdfPath: json['pdfPath'] as String? ?? '',
    );
  }

  final QuotationModel quotation;
  final String channel;
  final String recipient;
  final String whatsappUrl;
  final String mailtoUrl;
  final String pdfPath;
}

class QuotationLineInput {
  const QuotationLineInput({
    this.measurementId,
    this.productVariantId,
    this.productName,
    this.fabricSelectionNote,
    this.roomName,
    this.windowLabel,
    required this.description,
    required this.quantity,
    this.widthMm,
    this.heightMm,
    required this.unitPriceMinor,
  });

  final String? measurementId;
  final String? productVariantId;
  final String? productName;
  final String? fabricSelectionNote;
  final String? roomName;
  final String? windowLabel;
  final String description;
  final int quantity;
  final int? widthMm;
  final int? heightMm;
  final int unitPriceMinor;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'measurementId': measurementId,
        'productVariantId': productVariantId,
        if (productName != null && productName!.trim().isNotEmpty)
          'productName': productName!.trim(),
        if (fabricSelectionNote != null && fabricSelectionNote!.trim().isNotEmpty)
          'fabricSelectionNote': fabricSelectionNote!.trim(),
        if (roomName != null && roomName!.trim().isNotEmpty)
          'roomName': roomName!.trim(),
        if (windowLabel != null && windowLabel!.trim().isNotEmpty)
          'windowLabel': windowLabel!.trim(),
        'description': description.trim(),
        'quantity': quantity,
        'widthMm': widthMm,
        'heightMm': heightMm,
        'unitPriceMinor': unitPriceMinor,
      };
}

class QuotationTotalsPreview {
  const QuotationTotalsPreview({
    required this.subtotalMinor,
    required this.installationChargeMinor,
    required this.additionalChargeMinor,
    required this.discountMinor,
    required this.taxableValueMinor,
    required this.gstRatePercent,
    required this.taxMinor,
    required this.totalMinor,
  });

  final int subtotalMinor;
  final int installationChargeMinor;
  final int additionalChargeMinor;
  final int discountMinor;
  final int taxableValueMinor;
  final double gstRatePercent;
  final int taxMinor;
  final int totalMinor;
}

/// Exact integer/fixed-point decimal utilities matching backend Decimal.js HALF_UP logic.
abstract final class QuotationMoney {
  static int parseDecimalToMinor(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return 0;
    final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(cleaned);
    if (match == null) return 0;
    final whole = int.parse(match.group(1)!);
    final fracRaw = match.group(2) ?? '';
    final padded = '${fracRaw}000'.substring(0, 3);
    final firstTwo = int.parse(padded.substring(0, 2));
    final third = int.parse(padded.substring(2, 3));
    final roundedCents = third >= 5 ? firstTwo + 1 : firstTwo;
    return whole * 100 + roundedCents;
  }

  static String formatMinor(int minor) {
    final negative = minor < 0;
    final absMinor = minor.abs();
    final whole = absMinor ~/ 100;
    final cents = (absMinor % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}₹$whole.$cents';
  }

  static String minorToDecimalInput(int minor) {
    final whole = minor ~/ 100;
    final cents = (minor % 100).toString().padLeft(2, '0');
    return '$whole.$cents';
  }

  static QuotationTotalsPreview calculatePreview({
    required List<QuotationLineInput> items,
    required int installationChargeMinor,
    required int additionalChargeMinor,
    required int discountMinor,
    required double gstRatePercent,
  }) {
    final subtotal = items.fold<int>(
      0,
      (sum, item) => sum + (item.quantity * item.unitPriceMinor),
    );
    final gross = subtotal + installationChargeMinor + additionalChargeMinor;
    final clampedDiscount = discountMinor > gross ? gross : discountMinor;
    final taxable = gross - clampedDiscount;
    final gstBasisPoints = (gstRatePercent * 100).round();
    final taxNumerator = taxable * gstBasisPoints;
    final tax = (taxNumerator + 5000) ~/ 10000;
    final total = taxable + tax;
    return QuotationTotalsPreview(
      subtotalMinor: subtotal,
      installationChargeMinor: installationChargeMinor,
      additionalChargeMinor: additionalChargeMinor,
      discountMinor: clampedDiscount,
      taxableValueMinor: taxable,
      gstRatePercent: gstRatePercent,
      taxMinor: tax,
      totalMinor: total,
    );
  }
}
