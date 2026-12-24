class NotificationProviderStatus {
  const NotificationProviderStatus({
    required this.whatsappConfigured,
    required this.whatsappProvider,
    required this.emailConfigured,
    required this.emailProvider,
  });

  factory NotificationProviderStatus.fromJson(Map<String, dynamic> json) {
    final wa = json['whatsapp'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final email = json['email'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return NotificationProviderStatus(
      whatsappConfigured: wa['configured'] as bool? ?? false,
      whatsappProvider: wa['provider'] as String? ?? 'WHATSAPP_CLOUD_API',
      emailConfigured: email['configured'] as bool? ?? false,
      emailProvider: email['provider'] as String? ?? 'RESEND_EMAIL_API',
    );
  }

  final bool whatsappConfigured;
  final String whatsappProvider;
  final bool emailConfigured;
  final String emailProvider;
}

class NotificationTemplateModel {
  const NotificationTemplateModel({
    required this.key,
    required this.title,
    required this.audience,
    required this.defaultChannel,
    required this.whatsappTemplateName,
    required this.emailSubject,
  });

  factory NotificationTemplateModel.fromJson(Map<String, dynamic> json) {
    return NotificationTemplateModel(
      key: json['key'] as String? ?? '',
      title: json['title'] as String? ?? '',
      audience: json['audience'] as String? ?? 'CUSTOMER',
      defaultChannel: json['defaultChannel'] as String? ?? 'WHATSAPP',
      whatsappTemplateName: json['whatsappTemplateName'] as String? ?? '',
      emailSubject: json['emailSubject'] as String? ?? '',
    );
  }

  final String key;
  final String title;
  final String audience;
  final String defaultChannel;
  final String whatsappTemplateName;
  final String emailSubject;
}

class NotificationLogModel {
  const NotificationLogModel({
    required this.id,
    this.customerId,
    required this.audience,
    required this.channel,
    required this.templateKey,
    required this.recipient,
    required this.status,
    this.providerName,
    this.errorMessage,
    this.renderedSubject,
    this.renderedBody,
    required this.attempts,
    required this.createdAt,
  });

  factory NotificationLogModel.fromJson(Map<String, dynamic> json) {
    return NotificationLogModel(
      id: json['id'] as String? ?? '',
      customerId: json['customerId'] as String?,
      audience: json['audience'] as String? ?? 'CUSTOMER',
      channel: json['channel'] as String? ?? 'WHATSAPP',
      templateKey: json['templateKey'] as String? ?? '',
      recipient: json['recipient'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING',
      providerName: json['providerName'] as String?,
      errorMessage: json['errorMessage'] as String?,
      renderedSubject: json['renderedSubject'] as String?,
      renderedBody: json['renderedBody'] as String?,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  final String id;
  final String? customerId;
  final String audience;
  final String channel;
  final String templateKey;
  final String recipient;
  final String status;
  final String? providerName;
  final String? errorMessage;
  final String? renderedSubject;
  final String? renderedBody;
  final int attempts;
  final String createdAt;
}

class AppointmentCalendarLinks {
  const AppointmentCalendarLinks({
    required this.googleCalendarUrl,
    required this.outlookCalendarUrl,
    required this.icsPath,
    required this.icsUrl,
  });

  factory AppointmentCalendarLinks.fromJson(Map<String, dynamic> json) {
    return AppointmentCalendarLinks(
      googleCalendarUrl: json['googleCalendarUrl'] as String? ?? '',
      outlookCalendarUrl: json['outlookCalendarUrl'] as String? ?? '',
      icsPath: json['icsPath'] as String? ?? '',
      icsUrl: json['icsUrl'] as String? ?? '',
    );
  }

  final String googleCalendarUrl;
  final String outlookCalendarUrl;
  final String icsPath;
  final String icsUrl;
}

class CalendarFeedTokenInfo {
  const CalendarFeedTokenInfo({
    required this.token,
    required this.feedPath,
    required this.feedUrl,
  });

  factory CalendarFeedTokenInfo.fromJson(Map<String, dynamic> json) {
    return CalendarFeedTokenInfo(
      token: json['token'] as String? ?? '',
      feedPath: json['feedPath'] as String? ?? '',
      feedUrl: json['feedUrl'] as String? ?? '',
    );
  }

  final String token;
  final String feedPath;
  final String feedUrl;
}
