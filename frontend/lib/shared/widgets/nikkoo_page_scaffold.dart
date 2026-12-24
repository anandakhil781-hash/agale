import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/router/app_routes.dart';
import '../../core/seo/seo_metadata.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../../core/widgets/nikkoo_buttons.dart';
import '../services/analytics_service.dart';
import '../services/external_link_service.dart';
import 'nikkoo_footer.dart';
import 'nikkoo_nav_bar.dart';

/// Persistent shell frame providing responsive navigation, WhatsApp shortcut, mobile sticky CTA, SEO titles, and route analytics.
class NikkooAppShell extends ConsumerStatefulWidget {
  const NikkooAppShell({
    super.key,
    required this.currentRoute,
    required this.child,
  });

  final String currentRoute;
  final Widget child;

  static const List<NikkooNavItem> primaryNavItems = <NikkooNavItem>[
    NikkooNavItem(label: 'Home', route: AppRoutes.home),
    NikkooNavItem(label: 'Curtains', route: AppRoutes.curtains),
    NikkooNavItem(label: 'Roman Blinds', route: AppRoutes.romanBlinds),
    NikkooNavItem(label: 'PVC Blinds', route: AppRoutes.pvcBlinds),
    NikkooNavItem(label: 'Wooden Blinds', route: AppRoutes.woodenBlinds),
    NikkooNavItem(label: 'Projects', route: AppRoutes.projects),
    NikkooNavItem(label: 'About', route: AppRoutes.about),
    NikkooNavItem(label: 'Contact', route: AppRoutes.contact),
  ];

  @override
  ConsumerState<NikkooAppShell> createState() => _NikkooAppShellState();
}

class _NikkooAppShellState extends ConsumerState<NikkooAppShell> {
  String? _lastTrackedRoute;

  bool get _isCustomerPage =>
      !widget.currentRoute.startsWith(AppRoutes.admin) &&
      widget.currentRoute != AppRoutes.team;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recordRouteVisit());
  }

  @override
  void didUpdateWidget(covariant NikkooAppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentRoute != widget.currentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recordRouteVisit());
    }
  }

  void _recordRouteVisit() {
    if (!mounted || !_isCustomerPage) return;
    if (_lastTrackedRoute == widget.currentRoute) return;
    _lastTrackedRoute = widget.currentRoute;
    final analytics = ref.read(analyticsServiceProvider);
    final seo = NikkooSeoRegistry.forPath(widget.currentRoute);
    analytics.trackEvent(
      eventType: 'PAGE_VIEW',
      path: widget.currentRoute,
    );
    if (seo.categorySlug != null) {
      analytics.trackEvent(
        eventType: 'CATEGORY_VIEW',
        path: widget.currentRoute,
        categorySlug: seo.categorySlug,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    void navigate(String route) => context.go(route);
    final screenType = ResponsiveBreakpoints.of(context);
    final showMobileStickyBar =
        screenType.isMobile &&
        _isCustomerPage &&
        widget.currentRoute != AppRoutes.booking;
    final seo = NikkooSeoRegistry.forPath(widget.currentRoute);

    return Title(
      title: seo.title,
      color: NikkooColors.warmWhite,
      child: Scaffold(
        appBar: NikkooNavBar(
          items: NikkooAppShell.primaryNavItems,
          currentRoute: widget.currentRoute,
          onNavigate: navigate,
          onBookConsultation: () => navigate(AppRoutes.booking),
          onChatTap: () =>
              ref.read(externalLinkServiceProvider).openWhatsAppEnquiry(),
          onPhoneTap: () => ref
              .read(externalLinkServiceProvider)
              .openPhoneCall(AppConstants.contactPhone),
        ),
        endDrawer: NikkooNavDrawer(
          items: NikkooAppShell.primaryNavItems,
          currentRoute: widget.currentRoute,
          onNavigate: navigate,
          onBookConsultation: () => navigate(AppRoutes.booking),
        ),
        body: widget.child,
        floatingActionButton: _isCustomerPage && !showMobileStickyBar
            ? FloatingActionButton.extended(
                heroTag: 'whatsapp_enquiry_fab',
                backgroundColor: NikkooColors.sageGreen,
                foregroundColor: NikkooColors.charcoal,
                elevation: 2,
                onPressed: () => ref
                    .read(externalLinkServiceProvider)
                    .openWhatsAppEnquiry(),
                icon: const Icon(Icons.chat_rounded),
                label: const Text('WhatsApp'),
              )
            : null,
        bottomNavigationBar: showMobileStickyBar
            ? SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NikkooSpacing.md,
                    vertical: NikkooSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: NikkooColors.warmWhite,
                    border: Border(top: BorderSide(color: NikkooColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: NikkooPrimaryButton(
                          label: 'Book Free Appointment',
                          icon: Icons.calendar_today_rounded,
                          onPressed: () => navigate(AppRoutes.booking),
                        ),
                      ),
                      const SizedBox(width: NikkooSpacing.xs),
                      IconButton.filled(
                        tooltip: 'WhatsApp Enquiry',
                        style: IconButton.styleFrom(
                          backgroundColor: NikkooColors.sageGreen,
                          foregroundColor: NikkooColors.charcoal,
                          padding: const EdgeInsets.all(14),
                        ),
                        onPressed: () => ref
                            .read(externalLinkServiceProvider)
                            .openWhatsAppEnquiry(),
                        icon: const Icon(Icons.chat_rounded),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

/// Scrollable page body wrapper placing [NikkooFooter] cleanly at the bottom of each route.
class NikkooPageBody extends StatelessWidget {
  const NikkooPageBody({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                child,
                NikkooFooter(
                  onNavigate: (route) => context.go(route),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
