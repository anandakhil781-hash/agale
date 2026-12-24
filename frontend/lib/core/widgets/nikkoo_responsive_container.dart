import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../constants/nikkoo_spacing.dart';
import '../utils/responsive_breakpoints.dart';

/// Centered max-width container with responsive horizontal padding across desktop, tablet, and mobile.
class NikkooResponsiveContainer extends StatelessWidget {
  const NikkooResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppConstants.maxContentWidth,
    this.verticalPadding = 0,
    this.backgroundColor,
  });

  final Widget child;
  final double maxWidth;
  final double verticalPadding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = ResponsiveBreakpoints.horizontalPadding(screenWidth);

    final inner = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );

    if (backgroundColor == null) return inner;
    return ColoredBox(color: backgroundColor!, child: inner);
  }
}

/// Adaptive multi-column wrap grid switching between 1, 2, and 3 columns cleanly.
class NikkooResponsiveGrid extends StatelessWidget {
  const NikkooResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = NikkooSpacing.lg,
    this.maxColumns = 3,
  });

  final List<Widget> children;
  final double spacing;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rawColumns = ResponsiveBreakpoints.gridColumns(constraints.maxWidth);
        final columns = rawColumns > maxColumns ? maxColumns : rawColumns;
        final totalGap = spacing * (columns - 1);
        final itemWidth = (constraints.maxWidth - totalGap) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(
                width: itemWidth > 0 ? itemWidth : constraints.maxWidth,
                child: child,
              ),
          ],
        );
      },
    );
  }
}
