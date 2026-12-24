import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/app_logger.dart';
import 'analytics_service.dart';

/// Launches external WhatsApp, email, and phone links safely.
class ExternalLinkService {
  const ExternalLinkService(this._logger, [this._analytics]);

  final AppLogger _logger;
  final AnalyticsService? _analytics;

  Future<bool> openWhatsAppEnquiry({String? message}) async {
    _analytics?.trackEvent(
      eventType: 'WHATSAPP_CLICK',
      path: 'whatsapp_enquiry',
    );
    final text = message ??
        'Hello Nikkoo Curtains, I would like to book a free home consultation.';
    final uri = Uri.https(
      'wa.me',
      '/${AppConstants.whatsappDigits}',
      <String, String>{'text': text},
    );
    return _launch(uri);
  }

  Future<bool> openEmail({String? subject}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConstants.contactEmail,
      queryParameters: subject != null ? <String, String>{'subject': subject} : null,
    );
    return _launch(uri);
  }

  Future<bool> openPhoneCall(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-()]'), '');
    return _launch(Uri(scheme: 'tel', path: cleaned));
  }

  Future<bool> openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return false;
    return _launch(uri);
  }

  Future<bool> openDataPdf(Uint8List pdfBytes) async {
    if (pdfBytes.isEmpty) return false;
    final uri = Uri.dataFromBytes(pdfBytes, mimeType: 'application/pdf');
    return _launch(uri);
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (err, st) {
      _logger.warning('Could not launch $uri', error: err);
      _logger.error('Launch failure', error: err, stackTrace: st);
      return false;
    }
  }
}

final externalLinkServiceProvider = Provider<ExternalLinkService>((ref) {
  return ExternalLinkService(
    ref.watch(appLoggerProvider),
    ref.watch(analyticsServiceProvider),
  );
});
