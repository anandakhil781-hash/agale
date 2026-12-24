import 'package:flutter/material.dart';
import '../constants/nikkoo_spacing.dart';
import '../theme/nikkoo_colors.dart';

/// Consistent editorial section heading with optional pastel eyebrow pill and subtitle.
class NikkooSectionHeading extends StatelessWidget {
  const NikkooSectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.eyebrowColor = NikkooColors.lavender,
    this.alignment = CrossAxisAlignment.start,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Color eyebrowColor;
  final CrossAxisAlignment alignment;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textAlign = alignment == CrossAxisAlignment.center
        ? TextAlign.center
        : TextAlign.start;

    final content = Column(
      crossAxisAlignment: alignment,
      children: [
        if (eyebrow != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: NikkooSpacing.sm + 2,
              vertical: NikkooSpacing.xxs + 2,
            ),
            decoration: BoxDecoration(
              color: eyebrowColor,
              borderRadius: BorderRadius.circular(NikkooRadii.pill),
            ),
            child: Text(
              eyebrow!.toUpperCase(),
              style: textTheme.labelMedium?.copyWith(
                color: NikkooColors.charcoal,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: NikkooSpacing.sm),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: textAlign,
            style: textTheme.headlineMedium,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: NikkooSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Text(
              subtitle!,
              textAlign: textAlign,
              style: textTheme.bodyLarge?.copyWith(
                color: NikkooColors.charcoalMuted,
              ),
            ),
          ),
        ],
      ],
    );

    if (trailing == null) return content;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            crossAxisAlignment: alignment,
            children: [
              content,
              const SizedBox(height: NikkooSpacing.md),
              trailing!,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: content),
            const SizedBox(width: NikkooSpacing.lg),
            trailing!,
          ],
        );
      },
    );
  }
}
