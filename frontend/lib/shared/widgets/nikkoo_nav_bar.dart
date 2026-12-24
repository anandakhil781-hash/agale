import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../../core/widgets/nikkoo_buttons.dart';
import '../../core/widgets/nikkoo_responsive_container.dart';

/// Descriptor for a top-level navigation destination.
class NikkooNavItem {
  const NikkooNavItem({
    required this.label,
    required this.route,
  });

  final String label;
  final String route;
}

/// Top navigation bar adapting between desktop horizontal links and mobile/tablet menu button.
class NikkooNavBar extends StatelessWidget implements PreferredSizeWidget {
  const NikkooNavBar({
    super.key,
    required this.items,
    required this.currentRoute,
    required this.onNavigate,
    required this.onBookConsultation,
    this.onOpenMenu,
    this.onChatTap,
    this.onPhoneTap,
  });

  final List<NikkooNavItem> items;
  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onBookConsultation;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onChatTap;
  final VoidCallback? onPhoneTap;

  static const Color _coralCta = Color(0xFFB83E54);
  static const Color _topStripBg = Color(0xFF1E252B);

  @override
  Size get preferredSize => const Size.fromHeight(112);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = ResponsiveBreakpoints.classify(width).isDesktop;
    final showCenterNotice = width >= 640;

    return Material(
      color: NikkooColors.warmWhite,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 36,
            width: double.infinity,
            color: _topStripBg,
            child: NikkooResponsiveContainer(
              child: Row(
                children: [
                  InkWell(
                    onTap: onPhoneTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.phone_in_talk_outlined,
                            size: 14,
                            color: NikkooColors.warmWhite,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppConstants.contactPhone,
                            style: textTheme.labelMedium?.copyWith(
                              color: NikkooColors.warmWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showCenterNotice)
                    Expanded(
                      child: Text(
                        'Available in Bengaluru • Free Home Consultation',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: NikkooColors.warmWhite.withValues(alpha: 0.92),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  InkWell(
                    onTap: onChatTap,
                    borderRadius: BorderRadius.circular(NikkooRadii.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: Color(0xFF1F7A4C),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              size: 11,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Chat',
                            style: textTheme.labelMedium?.copyWith(
                              color: NikkooColors.warmWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 75,
            child: NikkooResponsiveContainer(
              child: Row(
                children: [
                  if (isDesktop)
                    _BrandLogo(
                      textTheme: textTheme,
                      onTap: () => onNavigate('/'),
                    )
                  else
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _BrandLogo(
                          textTheme: textTheme,
                          onTap: () => onNavigate('/'),
                        ),
                      ),
                    ),
                  if (isDesktop) ...[
                    const SizedBox(width: NikkooSpacing.md),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final item in items)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: TextButton(
                                    onPressed: () => onNavigate(item.route),
                                    style: TextButton.styleFrom(
                                      foregroundColor: NikkooColors.charcoal,
                                      backgroundColor: currentRoute == item.route
                                          ? NikkooColors.softCream
                                          : Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: NikkooSpacing.sm + 2,
                                        vertical: NikkooSpacing.xs + 2,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(NikkooRadii.pill),
                                      ),
                                    ),
                                    child: Text(
                                      item.label,
                                      style: textTheme.labelLarge?.copyWith(
                                        fontWeight: currentRoute == item.route
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: NikkooSpacing.sm),
                    NikkooPrimaryButton(
                      label: 'Free Consultation',
                      backgroundColor: _coralCta,
                      foregroundColor: Colors.white,
                      onPressed: onBookConsultation,
                    ),
                  ] else
                    IconButton(
                      tooltip: 'Open navigation menu',
                      icon: const Icon(Icons.menu_rounded),
                      onPressed: onOpenMenu ??
                          () => Scaffold.maybeOf(context)?.openEndDrawer(),
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({
    required this.textTheme,
    required this.onTap,
  });

  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(NikkooRadii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NikkooSpacing.xs,
          vertical: NikkooSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: NikkooColors.pastelPink,
                borderRadius: BorderRadius.circular(NikkooRadii.sm),
              ),
              child: const Icon(
                Icons.curtains_rounded,
                size: 18,
                color: NikkooColors.charcoal,
              ),
            ),
            const SizedBox(width: NikkooSpacing.sm),
            Flexible(
              child: Text(
                AppConstants.brandName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mobile and tablet slide-out navigation drawer.
class NikkooNavDrawer extends StatelessWidget {
  const NikkooNavDrawer({
    super.key,
    required this.items,
    required this.currentRoute,
    required this.onNavigate,
    required this.onBookConsultation,
  });

  final List<NikkooNavItem> items;
  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onBookConsultation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      backgroundColor: NikkooColors.warmWhite,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(NikkooSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppConstants.brandName,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: NikkooSpacing.lg),
              Expanded(
                child: ListView(
                  children: [
                    for (final item in items)
                      ListTile(
                        title: Text(item.label),
                        selected: currentRoute == item.route,
                        selectedTileColor: NikkooColors.pastelPink.withValues(alpha: 0.45),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(NikkooRadii.sm),
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          onNavigate(item.route);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: NikkooSpacing.md),
              NikkooPrimaryButton(
                label: 'Book Free Consultation',
                expanded: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onBookConsultation();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
