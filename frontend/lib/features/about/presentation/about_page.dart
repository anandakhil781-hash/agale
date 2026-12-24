import 'package:flutter/material.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/data/nikkoo_sample_catalog.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';

/// About Us page presenting Nikkoo Curtains' studio philosophy without fabricated claims.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                final storyCard = Container(
                  padding: const EdgeInsets.all(NikkooSpacing.xl),
                  decoration: BoxDecoration(
                    color: NikkooColors.softCream,
                    borderRadius: BorderRadius.circular(NikkooRadii.lg),
                    border: Border.all(color: NikkooColors.border),
                  ),
                  child: const NikkooSectionHeading(
                    eyebrow: 'About Nikkoo',
                    eyebrowColor: NikkooColors.sageGreen,
                    title: 'An online-first drapery studio built around your home’s natural light.',
                    subtitle:
                        'Nikkoo Curtains was created to replace crowded showrooms and guesswork online orders with a calm, doorstep-first experience—bringing curated curtain fabrics, Roman folds, PVC, and wooden blind samples directly to your windows.',
                  ),
                );

                final photo = ClipRRect(
                  borderRadius: BorderRadius.circular(NikkooRadii.lg),
                  child: AspectRatio(
                    aspectRatio: isWide ? 1.15 : 16 / 10,
                    child: Image.asset(
                      NikkooSampleCatalog.loungeImage,
                      fit: BoxFit.cover,
                    ),
                  ),
                );

                if (!isWide) {
                  return Column(
                    children: [
                      photo,
                      const SizedBox(height: NikkooSpacing.lg),
                      storyCard,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: storyCard),
                    const SizedBox(width: NikkooSpacing.lg),
                    Expanded(flex: 5, child: photo),
                  ],
                );
              },
            ),
          ),
        ),
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'How We Work',
                eyebrowColor: NikkooColors.pastelPink,
                title: 'Principles Behind Every Window',
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                children: [
                  _PillarCard(
                    color: NikkooColors.pastelPink,
                    title: 'Consultative Selection',
                    body:
                        'Instead of forcing instant online checkout, we help you compare fabric opacity, pleat styles, and hardware beside your walls and flooring.',
                    textTheme: textTheme,
                  ),
                  _PillarCard(
                    color: NikkooColors.lavender,
                    title: 'Measured Precision',
                    body:
                        'Every consultation records room-by-room width, ceiling height, and mount clearance so curtains hang cleanly and blinds sit flush.',
                    textTheme: textTheme,
                  ),
                  _PillarCard(
                    color: NikkooColors.sageGreen,
                    title: 'Accountable Delivery',
                    body:
                        'From itemised digital quotations to fabrication updates and final hardware mounting, one coordinated team stays responsible end-to-end.',
                    textTheme: textTheme,
                  ),
                ],
              ),
            ],
          ),
        ),
        const NikkooAppointmentBanner(
          backgroundColor: NikkooColors.sageGreen,
        ),
      ],
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({
    required this.color,
    required this.title,
    required this.body,
    required this.textTheme,
  });

  final Color color;
  final String title;
  final String body;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(NikkooSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(NikkooRadii.md),
        border: Border.all(color: NikkooColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Text(body, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
