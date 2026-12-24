import 'package:flutter/material.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/theme/nikkoo_colors.dart';

/// Explicit pill label indicating placeholder / sample content.
class SampleContentBadge extends StatelessWidget {
  const SampleContentBadge({
    super.key,
    this.label = 'Sample Content',
    this.backgroundColor = NikkooColors.butterYellow,
  });

  final String label;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NikkooSpacing.sm,
        vertical: NikkooSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(NikkooRadii.pill),
        border: Border.all(
          color: NikkooColors.charcoal.withValues(alpha: 0.14),
        ),
      ),
      child: Text(
        label,
        style: textTheme.labelMedium?.copyWith(
          color: NikkooColors.charcoal,
          fontSize: 11,
        ),
      ),
    );
  }
}
