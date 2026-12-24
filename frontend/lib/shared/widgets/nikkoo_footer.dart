import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../../core/widgets/nikkoo_responsive_container.dart';
import 'nikkoo_nav_bar.dart';

/// Responsive brand footer with collections, studio links, and contact details.
class NikkooFooter extends StatelessWidget {
  const NikkooFooter({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = ResponsiveBreakpoints.classify(width).isMobile;

    const collections = <NikkooNavItem>[
      NikkooNavItem(label: 'Curtains', route: '/curtains'),
      NikkooNavItem(label: 'Roman Blinds', route: '/roman-blinds'),
      NikkooNavItem(label: 'PVC Blinds', route: '/pvc-blinds'),
      NikkooNavItem(label: 'Wooden Blinds', route: '/wooden-blinds'),
    ];

    const studio = <NikkooNavItem>[
      NikkooNavItem(label: 'Projects', route: '/projects'),
      NikkooNavItem(label: 'About Nikkoo', route: '/about'),
      NikkooNavItem(label: 'Contact', route: '/contact'),
      NikkooNavItem(label: 'Admin Portal', route: '/admin'),
      NikkooNavItem(label: 'Team Portal', route: '/team'),
    ];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: NikkooColors.softCream,
        border: Border(top: BorderSide(color: NikkooColors.border)),
      ),
      child: NikkooResponsiveContainer(
        verticalPadding: NikkooSpacing.xxl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BrandColumn(textTheme: textTheme),
                  const SizedBox(height: NikkooSpacing.xl),
                  _LinkColumn(
                    heading: 'Collections',
                    items: collections,
                    onNavigate: onNavigate,
                  ),
                  const SizedBox(height: NikkooSpacing.lg),
                  _LinkColumn(
                    heading: 'Studio & Ops',
                    items: studio,
                    onNavigate: onNavigate,
                  ),
                  const SizedBox(height: NikkooSpacing.lg),
                  _ContactColumn(textTheme: textTheme),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: _BrandColumn(textTheme: textTheme),
                  ),
                  const SizedBox(width: NikkooSpacing.xl),
                  Expanded(
                    child: _LinkColumn(
                      heading: 'Collections',
                      items: collections,
                      onNavigate: onNavigate,
                    ),
                  ),
                  const SizedBox(width: NikkooSpacing.lg),
                  Expanded(
                    child: _LinkColumn(
                      heading: 'Studio & Ops',
                      items: studio,
                      onNavigate: onNavigate,
                    ),
                  ),
                  const SizedBox(width: NikkooSpacing.lg),
                  Expanded(
                    child: _ContactColumn(textTheme: textTheme),
                  ),
                ],
              ),
            const SizedBox(height: NikkooSpacing.xl),
            const Divider(),
            const SizedBox(height: NikkooSpacing.md),
            Text(
              '© 2026 ${AppConstants.brandName}. All rights reserved.',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandColumn extends StatelessWidget {
  const _BrandColumn({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppConstants.brandName, style: textTheme.titleLarge),
        const SizedBox(height: NikkooSpacing.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            AppConstants.brandTagline,
            style: textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({
    required this.heading,
    required this.items,
    required this.onNavigate,
  });

  final String heading;
  final List<NikkooNavItem> items;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: textTheme.titleMedium),
        const SizedBox(height: NikkooSpacing.sm),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: NikkooSpacing.xs),
            child: InkWell(
              onTap: () => onNavigate(item.route),
              child: Text(
                item.label,
                style: textTheme.bodyMedium?.copyWith(
                  color: NikkooColors.charcoal,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ContactColumn extends StatelessWidget {
  const _ContactColumn({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Contact', style: textTheme.titleMedium),
        const SizedBox(height: NikkooSpacing.sm),
        Text(AppConstants.contactEmail, style: textTheme.bodyMedium),
        const SizedBox(height: NikkooSpacing.xxs),
        Text(AppConstants.contactPhone, style: textTheme.bodyMedium),
        const SizedBox(height: NikkooSpacing.xxs),
        Text(AppConstants.showroomCity, style: textTheme.bodyMedium),
      ],
    );
  }
}
