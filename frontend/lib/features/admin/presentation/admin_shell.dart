import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/utils/responsive_breakpoints.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/presentation/auth_controller.dart';

class _AdminNavItem {
  const _AdminNavItem({
    required this.label,
    required this.route,
    required this.icon,
  });

  final String label;
  final String route;
  final IconData icon;
}

/// Responsive admin shell with role-filtered sidebar/drawer navigation and sign-out action.
class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.currentRoute,
    required this.child,
  });

  final String currentRoute;
  final Widget child;

  List<_AdminNavItem> _itemsForRole(StaffRole role) {
    return <_AdminNavItem>[
      const _AdminNavItem(
        label: 'Overview',
        route: AppRoutes.admin,
        icon: Icons.dashboard_outlined,
      ),
      if (role.canViewLeads)
        const _AdminNavItem(
          label: 'Leads',
          route: AppRoutes.adminLeads,
          icon: Icons.people_outline_rounded,
        ),
      if (role.canViewAppointments)
        const _AdminNavItem(
          label: 'Appointments',
          route: AppRoutes.adminAppointments,
          icon: Icons.calendar_month_outlined,
        ),
      if (role.canViewQuotations)
        const _AdminNavItem(
          label: 'Quotations',
          route: AppRoutes.adminQuotations,
          icon: Icons.request_quote_outlined,
        ),
      if (role.canViewOrders)
        const _AdminNavItem(
          label: 'Orders',
          route: AppRoutes.adminOrders,
          icon: Icons.local_shipping_outlined,
        ),
      if (role.canViewTeam)
        const _AdminNavItem(
          label: 'Team',
          route: AppRoutes.adminTeam,
          icon: Icons.badge_outlined,
        ),
      if (role.canViewNotifications)
        const _AdminNavItem(
          label: 'Notifications',
          route: AppRoutes.adminNotifications,
          icon: Icons.notifications_outlined,
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final role = user?.role ?? StaffRole.teamMember;
    final navItems = _itemsForRole(role);
    final isDesktop = ResponsiveBreakpoints.of(context).isDesktop;
    final textTheme = Theme.of(context).textTheme;

    Widget buildSidebarContent({bool closeOnTap = false}) {
      return Material(
        color: NikkooColors.softCream,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(NikkooSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nikkoo Admin', style: textTheme.titleLarge),
                    const SizedBox(height: NikkooSpacing.xs),
                    if (user != null) ...[
                      Text(user.fullName, style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: NikkooSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: NikkooColors.lavender,
                          borderRadius: BorderRadius.circular(NikkooRadii.pill),
                        ),
                        child: Text(
                          role.displayLabel,
                          style: textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(NikkooSpacing.sm),
                  children: [
                    for (final item in navItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          leading: Icon(item.icon, color: NikkooColors.charcoal),
                          title: Text(item.label),
                          selected: item.route == AppRoutes.admin
                              ? currentRoute == AppRoutes.admin
                              : currentRoute == item.route ||
                                  currentRoute.startsWith('${item.route}/'),
                          selectedTileColor: NikkooColors.pastelPink.withValues(alpha: 0.6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(NikkooRadii.sm),
                          ),
                          onTap: () {
                            if (closeOnTap) Navigator.of(context).pop();
                            context.go(item.route);
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.public_rounded),
                title: const Text('Customer Website'),
                onTap: () {
                  if (closeOnTap) Navigator.of(context).pop();
                  context.go(AppRoutes.home);
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: const Text('Sign Out'),
                onTap: () async {
                  if (closeOnTap) Navigator.of(context).pop();
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go(AppRoutes.adminLogin);
                },
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: NikkooColors.warmWhite,
      appBar: isDesktop
          ? null
          : AppBar(
              title: const Text('Nikkoo Operations'),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1),
              ),
            ),
      drawer: isDesktop ? null : Drawer(child: buildSidebarContent(closeOnTap: true)),
      body: Row(
        children: [
          if (isDesktop)
            SizedBox(
              width: 260,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: NikkooColors.border)),
                ),
                child: buildSidebarContent(),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(NikkooSpacing.xl),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
