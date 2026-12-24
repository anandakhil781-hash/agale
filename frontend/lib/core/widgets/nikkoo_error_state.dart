import 'package:flutter/material.dart';
import '../constants/nikkoo_spacing.dart';
import '../theme/nikkoo_colors.dart';
import 'nikkoo_buttons.dart';

/// Reusable error banner/card with optional retry action.
class NikkooErrorState extends StatelessWidget {
  const NikkooErrorState({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.onRetry,
    this.retryLabel = 'Try again',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(NikkooSpacing.lg),
          decoration: BoxDecoration(
            color: NikkooColors.errorSurface,
            borderRadius: BorderRadius.circular(NikkooRadii.md),
            border: Border.all(
              color: NikkooColors.error.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 32,
                color: NikkooColors.error,
              ),
              const SizedBox(height: NikkooSpacing.sm),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(color: NikkooColors.charcoal),
              ),
              const SizedBox(height: NikkooSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: NikkooColors.charcoalMuted,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: NikkooSpacing.md),
                NikkooSecondaryButton(
                  label: retryLabel,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
