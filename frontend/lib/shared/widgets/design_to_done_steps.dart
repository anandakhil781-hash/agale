import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/widgets/nikkoo_responsive_image.dart';

class _StepItem {
  const _StepItem({
    required this.number,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.altText,
    required this.desktopTopOffset,
  });

  final String number;
  final String title;
  final String description;
  final String imageAsset;
  final String altText;
  final double desktopTopOffset;
}

/// Editorial "Design to Done in 4 Steps" staggered showcase with dashed curve connector.
class DesignToDoneSteps extends StatelessWidget {
  const DesignToDoneSteps({super.key});

  static const Color _numeralRose = Color(0xFFB5455C);

  static const List<_StepItem> _steps = <_StepItem>[
    _StepItem(
      number: '1',
      title: 'Appointment',
      description: "Your vision, our expertise — let's start with a chat!",
      imageAsset: 'assets/images/step_1_appointment.jpg',
      altText:
          'Friendly Nikkoo Curtains consultant scheduling a free home appointment over headset',
      desktopTopOffset: 28,
    ),
    _StepItem(
      number: '2',
      title: 'Home Visit',
      description: 'We bring our expert design know-how right to your doorstep.',
      imageAsset: 'assets/images/step_2_home_visit.jpg',
      altText:
          'Nikkoo specialist arriving at a sunlit home doorstep to start a free consultation',
      desktopTopOffset: 64,
    ),
    _StepItem(
      number: '3',
      title: 'Customisation',
      description: 'Pick fabrics, colours and finishes tailored to your space.',
      imageAsset: 'assets/images/step_3_customisation.jpg',
      altText:
          'Consultant helping homeowners compare curtain fabric swatches and blind finishes',
      desktopTopOffset: 0,
    ),
    _StepItem(
      number: '4',
      title: 'Installation',
      description: 'Our team installs everything to perfection.',
      imageAsset: 'assets/images/step_4_installation.jpg',
      altText:
          'Specialist measuring and fitting custom curtains cleanly on tall sunlit windows',
      desktopTopOffset: 44,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Design to Done in 4 Steps',
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(
              fontFamily: 'Georgia',
              fontFamilyFallback: const <String>['Times New Roman', 'serif'],
              fontWeight: FontWeight.w700,
              color: NikkooColors.charcoal,
            ),
          ),
        ),
        const SizedBox(height: NikkooSpacing.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Text(
            'With our hassle-free, all-in-one service, you can go from design to done in 4 easy steps, all from the comfort of your home.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: NikkooColors.charcoalMuted,
            ),
          ),
        ),
        const SizedBox(height: NikkooSpacing.xxl),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            if (width >= 960) {
              return Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 60,
                    height: 150,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _DashedWaveConnectorPainter(
                          color: NikkooColors.charcoal.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < _steps.length; i++) ...[
                        if (i > 0) const SizedBox(width: NikkooSpacing.lg),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: _steps[i].desktopTopOffset,
                            ),
                            child: _StepTile(
                              item: _steps[i],
                              numeralColor: _numeralRose,
                              onTap: i == 0
                                  ? () => context.go(AppRoutes.booking)
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              );
            }

            if (width >= 600) {
              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _StepTile(
                          item: _steps[0],
                          numeralColor: _numeralRose,
                          onTap: () => context.go(AppRoutes.booking),
                        ),
                      ),
                      const SizedBox(width: NikkooSpacing.lg),
                      Expanded(
                        child: _StepTile(
                          item: _steps[1],
                          numeralColor: _numeralRose,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: NikkooSpacing.xl),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _StepTile(
                          item: _steps[2],
                          numeralColor: _numeralRose,
                        ),
                      ),
                      const SizedBox(width: NikkooSpacing.lg),
                      Expanded(
                        child: _StepTile(
                          item: _steps[3],
                          numeralColor: _numeralRose,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }

            return Column(
              children: [
                for (int i = 0; i < _steps.length; i++) ...[
                  _StepTile(
                    item: _steps[i],
                    numeralColor: _numeralRose,
                    onTap: i == 0 ? () => context.go(AppRoutes.booking) : null,
                  ),
                  if (i < _steps.length - 1)
                    const SizedBox(height: NikkooSpacing.xl),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.item,
    required this.numeralColor,
    this.onTap,
  });

  final _StepItem item;
  final Color numeralColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(NikkooRadii.md),
            border: Border.all(color: NikkooColors.border),
            boxShadow: [
              BoxShadow(
                color: NikkooColors.charcoal.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AspectRatio(
            aspectRatio: 16 / 11,
            child: NikkooResponsiveImage(
              source: item.imageAsset,
              altText: item.altText,
              borderRadius: BorderRadius.circular(NikkooRadii.md),
            ),
          ),
        ),
        const SizedBox(height: NikkooSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.number,
              style: TextStyle(
                fontFamily: 'Georgia',
                fontFamilyFallback: const <String>['Times New Roman', 'serif'],
                fontSize: 56,
                height: 0.92,
                fontWeight: FontWeight.w500,
                color: numeralColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: textTheme.titleLarge?.copyWith(
                      fontFamily: 'Georgia',
                      fontFamilyFallback: const <String>[
                        'Times New Roman',
                        'serif',
                      ],
                      fontWeight: FontWeight.w600,
                      color: NikkooColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: NikkooColors.charcoalMuted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );

    if (onTap != null) {
      content = InkWell(
        borderRadius: BorderRadius.circular(NikkooRadii.md),
        onTap: onTap,
        child: content,
      );
    }

    return content;
  }
}

class _DashedWaveConnectorPainter extends CustomPainter {
  const _DashedWaveConnectorPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.10, size.height * 0.25)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.98,
        size.width * 0.34,
        size.height * 0.98,
        size.width * 0.45,
        size.height * 0.48,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.05,
        size.width * 0.66,
        size.height * 0.72,
        size.width * 0.88,
        size.height * 0.42,
      );

    const dashLength = 7.0;
    const gapLength = 6.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedWaveConnectorPainter oldDelegate) =>
      oldDelegate.color != color;
}
