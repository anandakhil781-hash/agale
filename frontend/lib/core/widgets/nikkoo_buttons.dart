import 'package:flutter/material.dart';
import '../constants/nikkoo_spacing.dart';
import '../theme/nikkoo_colors.dart';

/// Primary CTA button styled with charcoal fill and soft rounded geometry.
class NikkooPrimaryButton extends StatelessWidget {
  const NikkooPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? NikkooColors.charcoal;
    final fg = foregroundColor ?? NikkooColors.warmWhite;

    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: NikkooColors.border,
        disabledForegroundColor: NikkooColors.charcoalSubtle,
        padding: const EdgeInsets.symmetric(
          horizontal: NikkooSpacing.lg,
          vertical: NikkooSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.pill),
        ),
      ),
      child: isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(fg),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: NikkooSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Secondary button with pastel tint or subtle charcoal outline.
class NikkooSecondaryButton extends StatelessWidget {
  const NikkooSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.pastelBackground,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? pastelBackground;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: pastelBackground ?? NikkooColors.warmWhite,
        foregroundColor: NikkooColors.charcoal,
        side: const BorderSide(color: NikkooColors.charcoal, width: 1.2),
        padding: const EdgeInsets.symmetric(
          horizontal: NikkooSpacing.lg,
          vertical: NikkooSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NikkooRadii.pill),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: NikkooSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
