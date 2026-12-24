import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'nikkoo_colors.dart';

/// Rounded heading font (Nunito) paired with a clean body font (Plus Jakarta Sans).
abstract final class NikkooTypography {
  static TextStyle _headingStyle({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = -0.2,
    bool useGoogleFonts = true,
  }) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: NikkooColors.charcoal,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.nunito(textStyle: base);
  }

  static TextStyle _bodyStyle({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    Color color = NikkooColors.charcoal,
    double letterSpacing = 0,
    bool useGoogleFonts = true,
  }) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.plusJakartaSans(textStyle: base);
  }

  static TextTheme buildTextTheme({bool useGoogleFonts = true}) {
    return TextTheme(
      displayLarge: _headingStyle(
        fontSize: 48,
        fontWeight: FontWeight.w800,
        height: 1.12,
        letterSpacing: -0.6,
        useGoogleFonts: useGoogleFonts,
      ),
      displayMedium: _headingStyle(
        fontSize: 38,
        fontWeight: FontWeight.w800,
        height: 1.16,
        letterSpacing: -0.4,
        useGoogleFonts: useGoogleFonts,
      ),
      headlineLarge: _headingStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
        useGoogleFonts: useGoogleFonts,
      ),
      headlineMedium: _headingStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.25,
        useGoogleFonts: useGoogleFonts,
      ),
      headlineSmall: _headingStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.3,
        useGoogleFonts: useGoogleFonts,
      ),
      titleLarge: _headingStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.35,
        letterSpacing: 0,
        useGoogleFonts: useGoogleFonts,
      ),
      titleMedium: _bodyStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
        useGoogleFonts: useGoogleFonts,
      ),
      bodyLarge: _bodyStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: NikkooColors.charcoal,
        useGoogleFonts: useGoogleFonts,
      ),
      bodyMedium: _bodyStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: NikkooColors.charcoalMuted,
        useGoogleFonts: useGoogleFonts,
      ),
      bodySmall: _bodyStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: NikkooColors.charcoalSubtle,
        useGoogleFonts: useGoogleFonts,
      ),
      labelLarge: _bodyStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.2,
        useGoogleFonts: useGoogleFonts,
      ),
      labelMedium: _bodyStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.6,
        useGoogleFonts: useGoogleFonts,
      ),
    );
  }
}
