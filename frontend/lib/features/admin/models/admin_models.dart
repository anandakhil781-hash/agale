class AdminPaginationMeta {
  const AdminPaginationMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory AdminPaginationMeta.fromJson(Map<String, dynamic> json) {
    return AdminPaginationMeta(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  final int page;
  final int limit;
  final int total;
  final int totalPages;
}

class PaginatedAdminList<T> {
  const PaginatedAdminList({
    required this.items,
    required this.meta,
  });

  final List<T> items;
  final AdminPaginationMeta meta;
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalLeads,
    required this.newEnquiries,
    required this.upcomingAppointments,
    required this.completedVisits,
    required this.pendingQuotations,
    required this.approvedQuotations,
    required this.activeOrders,
    required this.pendingInstallations,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalLeads: (json['totalLeads'] as num?)?.toInt() ?? 0,
      newEnquiries: (json['newEnquiries'] as num?)?.toInt() ?? 0,
      upcomingAppointments: (json['upcomingAppointments'] as num?)?.toInt() ?? 0,
      completedVisits: (json['completedVisits'] as num?)?.toInt() ?? 0,
      pendingQuotations: (json['pendingQuotations'] as num?)?.toInt() ?? 0,
      approvedQuotations: (json['approvedQuotations'] as num?)?.toInt() ?? 0,
      activeOrders: (json['activeOrders'] as num?)?.toInt() ?? 0,
      pendingInstallations: (json['pendingInstallations'] as num?)?.toInt() ?? 0,
    );
  }

  final int totalLeads;
  final int newEnquiries;
  final int upcomingAppointments;
  final int completedVisits;
  final int pendingQuotations;
  final int approvedQuotations;
  final int activeOrders;
  final int pendingInstallations;
}

class AdminCustomer {
  const AdminCustomer({
    required this.id,
    required this.fullName,
    required this.phone,
    this.whatsappPhone,
    this.email,
    this.addressLine1,
    this.city,
    this.pincode,
    this.whatsappOptIn = false,
    this.emailOptIn = false,
    this.preferredChannel = 'WHATSAPP',
    this.consentAcceptedAt,
    this.mapDirectionsUrl,
  });

  factory AdminCustomer.fromJson(Map<String, dynamic> json) {
    return AdminCustomer(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      whatsappPhone: json['whatsappPhone'] as String?,
      email: json['email'] as String?,
      addressLine1: json['addressLine1'] as String?,
      city: json['city'] as String?,
      pincode: json['pincode'] as String?,
      whatsappOptIn: json['whatsappOptIn'] as bool? ?? false,
      emailOptIn: json['emailOptIn'] as bool? ?? false,
      preferredChannel: json['preferredChannel'] as String? ?? 'WHATSAPP',
      consentAcceptedAt: json['consentAcceptedAt'] as String?,
      mapDirectionsUrl: json['mapDirectionsUrl'] as String?,
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String? whatsappPhone;
  final String? email;
  final String? addressLine1;
  final String? city;
  final String? pincode;
  final bool whatsappOptIn;
  final bool emailOptIn;
  final String preferredChannel;
  final String? consentAcceptedAt;
  final String? mapDirectionsUrl;
}

class AdminLead {
  const AdminLead({
    required this.id,
    required this.customerId,
    this.customerName,
    required this.source,
    required this.status,
    this.assignedToId,
    this.estimatedBudgetMinor,
    this.notes,
    this.lostReason,
    required this.createdAt,
  });

  factory AdminLead.fromJson(Map<String, dynamic> json) {
    return AdminLead(
      id: json['id'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String?,
      source: json['source'] as String? ?? 'MANUAL',
      status: json['status'] as String? ?? 'NEW',
      assignedToId: json['assignedToId'] as String?,
      estimatedBudgetMinor: (json['estimatedBudgetMinor'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      lostReason: json['lostReason'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  final String id;
  final String customerId;
  final String? customerName;
  final String source;
  final String status;
  final String? assignedToId;
  final int? estimatedBudgetMinor;
  final String? notes;
  final String? lostReason;
  final String createdAt;
}

class AdminLeadDetail {
  const AdminLeadDetail({
    required this.lead,
    required this.customer,
    required this.appointments,
    required this.quotationCount,
    required this.orderCount,
  });

  factory AdminLeadDetail.fromJson(Map<String, dynamic> json) {
    final apptsRaw = json['appointments'] as List<dynamic>? ?? const <dynamic>[];
    return AdminLeadDetail(
      lead: AdminLead.fromJson(json),
      customer: AdminCustomer.fromJson(
        json['customer'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      appointments: apptsRaw
          .whereType<Map<String, dynamic>>()
          .map(AdminAppointment.fromJson)
          .toList(),
      quotationCount: (json['quotationCount'] as num?)?.toInt() ?? 0,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
    );
  }

  final AdminLead lead;
  final AdminCustomer customer;
  final List<AdminAppointment> appointments;
  final int quotationCount;
  final int orderCount;
}

class AdminAppointment {
  const AdminAppointment({
    required this.id,
    required this.bookingReference,
    required this.customerId,
    this.customerName,
    this.customerPhone,
    this.customerWhatsapp,
    this.assignedToId,
    required this.scheduledDate,
    required this.timeSlot,
    required this.propertyLocation,
    required this.address,
    this.mapDirectionsUrl,
    required this.propertyType,
    required this.homeStage,
    required this.roomCount,
    required this.productInterests,
    this.customerPhotoKeys = const <String>[],
    this.siteVisitId,
    this.siteVisitStatus,
    required this.status,
    this.customerNotes,
    this.internalNotes,
  });

  factory AdminAppointment.fromJson(Map<String, dynamic> json) {
    return AdminAppointment(
      id: json['id'] as String? ?? '',
      bookingReference: json['bookingReference'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      customerWhatsapp: json['customerWhatsapp'] as String?,
      assignedToId: json['assignedToId'] as String?,
      scheduledDate: json['scheduledDate'] as String? ?? '',
      timeSlot: json['timeSlot'] as String? ?? '',
      propertyLocation: json['propertyLocation'] as String? ?? '',
      address: json['address'] as String? ?? '',
      mapDirectionsUrl: json['mapDirectionsUrl'] as String?,
      propertyType: json['propertyType'] as String? ?? '',
      homeStage: json['homeStage'] as String? ?? '',
      roomCount: (json['roomCount'] as num?)?.toInt() ?? 1,
      productInterests:
          (json['productInterests'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(),
      customerPhotoKeys:
          (json['customerPhotoKeys'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(),
      siteVisitId: json['siteVisitId'] as String?,
      siteVisitStatus: json['siteVisitStatus'] as String?,
      status: json['status'] as String? ?? 'REQUESTED',
      customerNotes: json['customerNotes'] as String?,
      internalNotes: json['internalNotes'] as String?,
    );
  }

  final String id;
  final String bookingReference;
  final String customerId;
  final String? customerName;
  final String? customerPhone;
  final String? customerWhatsapp;
  final String? assignedToId;
  final String scheduledDate;
  final String timeSlot;
  final String propertyLocation;
  final String address;
  final String? mapDirectionsUrl;
  final String propertyType;
  final String homeStage;
  final int roomCount;
  final List<String> productInterests;
  final List<String> customerPhotoKeys;
  final String? siteVisitId;
  final String? siteVisitStatus;
  final String status;
  final String? customerNotes;
  final String? internalNotes;
}

class AdminTeamMember {
  const AdminTeamMember({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.isActive,
  });

  factory AdminTeamMember.fromJson(Map<String, dynamic> json) {
    return AdminTeamMember(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? 'TEAM_MEMBER',
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final bool isActive;
}

class TeamWorkload {
  const TeamWorkload({
    required this.member,
    required this.appointments,
  });

  factory TeamWorkload.fromJson(Map<String, dynamic> json) {
    final apptsRaw = json['appointments'] as List<dynamic>? ?? const <dynamic>[];
    return TeamWorkload(
      member: AdminTeamMember.fromJson(
        json['member'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      appointments: apptsRaw
          .whereType<Map<String, dynamic>>()
          .map(AdminAppointment.fromJson)
          .toList(),
    );
  }

  final AdminTeamMember member;
  final List<AdminAppointment> appointments;
}

class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.orderNumber,
    this.quotationId,
    required this.customerId,
    this.installerId,
    required this.status,
    required this.totalMinor,
    required this.paidMinor,
    int? remainingBalanceMinor,
    this.installationDate,
    this.installedAt,
    this.handoverAt,
    this.handoverReceivedBy,
    this.handoverNotes,
    this.notes,
    this.createdAt,
  }) : remainingBalanceMinor =
            remainingBalanceMinor ??
            (totalMinor > paidMinor ? totalMinor - paidMinor : 0);

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    final total = (json['totalMinor'] as num?)?.toInt() ?? 0;
    final paid = (json['paidMinor'] as num?)?.toInt() ?? 0;
    final remaining = (json['remainingBalanceMinor'] as num?)?.toInt() ??
        (total > paid ? total - paid : 0);
    return AdminOrder(
      id: json['id'] as String? ?? '',
      orderNumber: json['orderNumber'] as String? ?? '',
      quotationId: json['quotationId'] as String?,
      customerId: json['customerId'] as String? ?? '',
      installerId: json['installerId'] as String?,
      status: json['status'] as String? ?? 'CONFIRMED',
      totalMinor: total,
      paidMinor: paid,
      remainingBalanceMinor: remaining,
      installationDate: json['installationDate'] as String?,
      installedAt: json['installedAt'] as String?,
      handoverAt: json['handoverAt'] as String?,
      handoverReceivedBy: json['handoverReceivedBy'] as String?,
      handoverNotes: json['handoverNotes'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String orderNumber;
  final String? quotationId;
  final String customerId;
  final String? installerId;
  final String status;
  final int totalMinor;
  final int paidMinor;
  final int remainingBalanceMinor;
  final String? installationDate;
  final String? installedAt;
  final String? handoverAt;
  final String? handoverReceivedBy;
  final String? handoverNotes;
  final String? notes;
  final String? createdAt;
}

class AdminPaymentRecord {
  const AdminPaymentRecord({
    required this.id,
    required this.orderId,
    required this.amountMinor,
    required this.method,
    this.reference,
    required this.paidAt,
  });

  factory AdminPaymentRecord.fromJson(Map<String, dynamic> json) {
    return AdminPaymentRecord(
      id: json['id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      method: json['method'] as String? ?? 'UPI',
      reference: json['reference'] as String?,
      paidAt: json['paidAt'] as String? ?? '',
    );
  }

  final String id;
  final String orderId;
  final int amountMinor;
  final String method;
  final String? reference;
  final String paidAt;
}
