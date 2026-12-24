import 'package:flutter/material.dart';
import '../constants/nikkoo_spacing.dart';
import '../theme/nikkoo_colors.dart';

/// Centered loading indicator with optional editorial message.
class NikkooLoadingState extends StatelessWidget {
  const NikkooLoadingState({
    super.key,
    this.message = 'Loading...',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NikkooSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(NikkooSpacing.md),
              decoration: const BoxDecoration(
                color: NikkooColors.softCream,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: NikkooColors.charcoal,
                ),
              ),
            ),
            const SizedBox(height: NikkooSpacing.md),
            Text(
              message,
              style: textTheme.bodyMedium?.copyWith(
                color: NikkooColors.charcoalMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft pastel skeleton placeholder box for loading cards and sections.
class NikkooSkeletonBox extends StatelessWidget {
  const NikkooSkeletonBox({
    super.key,
    this.width = double.infinity,
    this.height = 18,
    this.borderRadius = NikkooRadii.sm,
    this.color = NikkooColors.softCream,
  });

  final double width;
  final double height;
  final double borderRadius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
