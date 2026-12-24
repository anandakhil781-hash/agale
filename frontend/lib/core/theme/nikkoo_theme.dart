import 'package:flutter/material.dart';
import '../constants/nikkoo_spacing.dart';
import 'nikkoo_colors.dart';
import 'nikkoo_typography.dart';

/// Application Material 3 theme for Nikkoo Curtains.
abstract final class NikkooTheme {
  static ThemeData light({bool useGoogleFonts = true}) {
    final textTheme = NikkooTypography.buildTextTheme(
      useGoogleFonts: useGoogleFonts,
    );

    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: NikkooColors.charcoal,
      onPrimary: NikkooColors.warmWhite,
      primaryContainer: NikkooColors.pastelPink,
      onPrimaryContainer: NikkooColors.charcoal,
      secondary: NikkooColors.sageGreen,
      onSecondary: NikkooColors.charcoal,
      secondaryContainer: NikkooColors.lavender,
      onSecondaryContainer: NikkooColors.charcoal,
      tertiary: NikkooColors.lightPeach,
      onTertiary: NikkooColors.charcoal,
      tertiaryContainer: NikkooColors.butterYellow,
      onTertiaryContainer: NikkooColors.charcoal,
      surface: NikkooColors.warmWhite,
      onSurface: NikkooColors.charcoal,
      surfaceContainerHighest: NikkooColors.softCream,
      outline: NikkooColors.border,
      error: NikkooColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: NikkooColors.warmWhite,
      textTheme: textTheme,
      dividerColor: NikkooColors.border,
      extensions: const <ThemeExtension<dynamic>>[
        NikkooPaletteExtension.light,
      ],
      appBarTheme: const AppBarTheme(
        backgroundColor: NikkooColors.warmWhite,
        foregroundColor: NikkooColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: NikkooColors.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.md),
          side: const BorderSide(color: NikkooColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NikkooColors.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NikkooSpacing.md,
          vertical: NikkooSpacing.sm + 2,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: NikkooColors.charcoalSubtle),
        labelStyle: textTheme.bodyMedium?.copyWith(color: NikkooColors.charcoalMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.sm),
          borderSide: const BorderSide(color: NikkooColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.sm),
          borderSide: const BorderSide(color: NikkooColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.sm),
          borderSide: const BorderSide(color: NikkooColors.charcoal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.sm),
          borderSide: const BorderSide(color: NikkooColors.error),
        ),
      ),
    );
  }
}
