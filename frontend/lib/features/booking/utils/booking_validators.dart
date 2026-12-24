/// Input validators for Indian mobile numbers, emails, and booking fields.
abstract final class BookingValidators {
  static final RegExp _indianMobileRegex = RegExp(r'^(?:\+?91|0)?([6-9]\d{9})$');
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? normalizeIndianMobile(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    final match = _indianMobileRegex.firstMatch(cleaned);
    if (match == null) return null;
    return '+91${match.group(1)}';
  }

  static String? validateRequired(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required';
    }
    return null;
  }

  static String? validateIndianMobile(String? value, {String label = 'Mobile number'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    if (normalizeIndianMobile(value) == null) {
      return 'Enter a valid 10-digit Indian mobile number (starting 6–9)';
    }
    return null;
  }

  static String? validateOptionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }
}
