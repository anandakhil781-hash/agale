import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/widgets/nikkoo_buttons.dart';
import '../../core/widgets/nikkoo_responsive_container.dart';
import '../services/external_link_service.dart';

/// Reusable conversion banner inviting visitors to schedule a free home appointment.
class NikkooAppointmentBanner extends ConsumerWidget {
  const NikkooAppointmentBanner({
    super.key,
    this.title = 'Ready to dress your windows with care?',
    this.subtitle =
        'Book a complimentary home visit. We bring curated fabric swatches, take exact measurements, and provide a tailored quotation.',
    this.backgroundColor = NikkooColors.pastelPink,
  });

  final String title;
  final String subtitle;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return NikkooResponsiveContainer(
      verticalPadding: NikkooSpacing.xl,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(NikkooSpacing.xl),
        decoration: BoxDecoration(
          color: backgroundColor.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(NikkooRadii.lg),
          border: Border.all(color: NikkooColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 720;
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.headlineMedium),
                const SizedBox(height: NikkooSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    subtitle,
                    style: textTheme.bodyLarge?.copyWith(
                      color: NikkooColors.charcoalMuted,
                    ),
                  ),
                ),
              ],
            );

            final actions = Wrap(
              spacing: NikkooSpacing.sm,
              runSpacing: NikkooSpacing.sm,
              children: [
                NikkooPrimaryButton(
                  label: 'Book a Free Home Appointment',
                  icon: Icons.event_available_rounded,
                  onPressed: () => context.go(AppRoutes.booking),
                ),
                NikkooSecondaryButton(
                  label: 'WhatsApp Enquiry',
                  icon: Icons.chat_bubble_outline_rounded,
                  pastelBackground: NikkooColors.warmWhite,
                  onPressed: () => ref
                      .read(externalLinkServiceProvider)
                      .openWhatsAppEnquiry(),
                ),
              ],
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  copy,
                  const SizedBox(height: NikkooSpacing.lg),
                  actions,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: copy),
                const SizedBox(width: NikkooSpacing.xl),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
