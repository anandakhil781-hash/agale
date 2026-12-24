import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/widgets/nikkoo_buttons.dart';
import '../../core/widgets/nikkoo_responsive_container.dart';
import '../../core/widgets/nikkoo_section_heading.dart';

/// Shared foundational placeholder shell for feature routes prior to feature implementation.
class FoundationSectionPage extends StatelessWidget {
  const FoundationSectionPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.eyebrowColor = NikkooColors.lavender,
    this.primaryActionLabel = 'Book Free Consultation',
    this.onPrimaryAction,
    this.secondaryActionLabel = 'Back to Home',
    this.onSecondaryAction,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Color eyebrowColor;
  final String primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return NikkooResponsiveContainer(
      verticalPadding: NikkooSpacing.xxl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(NikkooSpacing.xl),
            decoration: BoxDecoration(
              color: NikkooColors.softCream,
              borderRadius: BorderRadius.circular(NikkooRadii.lg),
              border: Border.all(color: NikkooColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NikkooSectionHeading(
                  eyebrow: eyebrow,
                  eyebrowColor: eyebrowColor,
                  title: title,
                  subtitle: subtitle,
                ),
                const SizedBox(height: NikkooSpacing.lg),
                Wrap(
                  spacing: NikkooSpacing.md,
                  runSpacing: NikkooSpacing.sm,
                  children: [
                    NikkooPrimaryButton(
                      label: primaryActionLabel,
                      onPressed: onPrimaryAction ?? () => context.go('/book-consultation'),
                    ),
                    NikkooSecondaryButton(
                      label: secondaryActionLabel,
                      onPressed: onSecondaryAction ?? () => context.go('/'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
