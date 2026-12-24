import 'package:flutter/material.dart';

/// Nikkoo Curtains brand color palette: warm white canvas, soft pastels, and charcoal ink.
abstract final class NikkooColors {
  // Canvas & Neutrals
  static const Color warmWhite = Color(0xFFFFFDF9);
  static const Color softCream = Color(0xFFF9F4EC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE7DFD3);

  // Typography (Charcoal)
  static const Color charcoal = Color(0xFF23211E);
  static const Color charcoalMuted = Color(0xFF5D5750);
  static const Color charcoalSubtle = Color(0xFF8C847B);

  // Brand Pastels
  static const Color pastelPink = Color(0xFFF8D7E0);
  static const Color lavender = Color(0xFFE6DDF7);
  static const Color butterYellow = Color(0xFFFBF0B8);
  static const Color sageGreen = Color(0xFFCFE2D4);
  static const Color lightPeach = Color(0xFFFCE1CE);
  static const Color softSkyBlue = Color(0xFFD7ECFA);

  // Semantic Accents
  static const Color sageAccent = Color(0xFF4F7259);
  static const Color peachAccent = Color(0xFFC86D44);
  static const Color error = Color(0xFFB3261E);
  static const Color errorSurface = Color(0xFFFCEAE8);
}

/// Exposes Nikkoo's pastel tokens cleanly through `Theme.of(context).extension`.
class NikkooPaletteExtension extends ThemeExtension<NikkooPaletteExtension> {
  const NikkooPaletteExtension({
    required this.warmWhite,
    required this.softCream,
    required this.pastelPink,
    required this.lavender,
    required this.butterYellow,
    required this.sageGreen,
    required this.lightPeach,
    required this.softSkyBlue,
    required this.charcoal,
    required this.charcoalMuted,
  });

  static const NikkooPaletteExtension light = NikkooPaletteExtension(
    warmWhite: NikkooColors.warmWhite,
    softCream: NikkooColors.softCream,
    pastelPink: NikkooColors.pastelPink,
    lavender: NikkooColors.lavender,
    butterYellow: NikkooColors.butterYellow,
    sageGreen: NikkooColors.sageGreen,
    lightPeach: NikkooColors.lightPeach,
    softSkyBlue: NikkooColors.softSkyBlue,
    charcoal: NikkooColors.charcoal,
    charcoalMuted: NikkooColors.charcoalMuted,
  );

  final Color warmWhite;
  final Color softCream;
  final Color pastelPink;
  final Color lavender;
  final Color butterYellow;
  final Color sageGreen;
  final Color lightPeach;
  final Color softSkyBlue;
  final Color charcoal;
  final Color charcoalMuted;

  @override
  ThemeExtension<NikkooPaletteExtension> copyWith({
    Color? warmWhite,
    Color? softCream,
    Color? pastelPink,
    Color? lavender,
    Color? butterYellow,
    Color? sageGreen,
    Color? lightPeach,
    Color? softSkyBlue,
    Color? charcoal,
    Color? charcoalMuted,
  }) {
    return NikkooPaletteExtension(
      warmWhite: warmWhite ?? this.warmWhite,
      softCream: softCream ?? this.softCream,
      pastelPink: pastelPink ?? this.pastelPink,
      lavender: lavender ?? this.lavender,
      butterYellow: butterYellow ?? this.butterYellow,
      sageGreen: sageGreen ?? this.sageGreen,
      lightPeach: lightPeach ?? this.lightPeach,
      softSkyBlue: softSkyBlue ?? this.softSkyBlue,
      charcoal: charcoal ?? this.charcoal,
      charcoalMuted: charcoalMuted ?? this.charcoalMuted,
    );
  }

  @override
  ThemeExtension<NikkooPaletteExtension> lerp(
    covariant ThemeExtension<NikkooPaletteExtension>? other,
    double t,
  ) {
    if (other is! NikkooPaletteExtension) return this;
    return NikkooPaletteExtension(
      warmWhite: Color.lerp(warmWhite, other.warmWhite, t)!,
      softCream: Color.lerp(softCream, other.softCream, t)!,
      pastelPink: Color.lerp(pastelPink, other.pastelPink, t)!,
      lavender: Color.lerp(lavender, other.lavender, t)!,
      butterYellow: Color.lerp(butterYellow, other.butterYellow, t)!,
      sageGreen: Color.lerp(sageGreen, other.sageGreen, t)!,
      lightPeach: Color.lerp(lightPeach, other.lightPeach, t)!,
      softSkyBlue: Color.lerp(softSkyBlue, other.softSkyBlue, t)!,
      charcoal: Color.lerp(charcoal, other.charcoal, t)!,
      charcoalMuted: Color.lerp(charcoalMuted, other.charcoalMuted, t)!,
    );
  }
}
