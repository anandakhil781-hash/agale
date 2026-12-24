import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/nikkoo_error_state.dart';
import '../../features/about/presentation/about_page.dart';
import '../../features/admin/appointments/presentation/admin_appointments_page.dart';
import '../../features/admin/dashboard/presentation/admin_dashboard_page.dart';
import '../../features/admin/leads/presentation/admin_leads_page.dart';
import '../../features/admin/orders/presentation/admin_orders_page.dart';
import '../../features/admin/notifications/presentation/admin_notifications_page.dart';
import '../../features/admin/presentation/admin_shell.dart';
import '../../features/admin/quotations/presentation/admin_quotations_page.dart';
import '../../features/admin/quotations/presentation/quotation_builder_page.dart';
import '../../features/admin/quotations/presentation/quotation_detail_page.dart';
import '../../features/admin/team/presentation/admin_team_page.dart';
import '../../features/auth/presentation/admin_login_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/booking/presentation/booking_page.dart';
import '../../features/catalog/presentation/catalogue_page.dart';
import '../../features/catalog/presentation/product_detail_page.dart';
import '../../features/contact/presentation/contact_page.dart';
import '../../features/curtains/presentation/curtains_page.dart';
import '../../features/field_team/presentation/site_visit_workspace_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/projects/presentation/projects_page.dart';
import '../../features/pvc_blinds/presentation/pvc_blinds_page.dart';
import '../../features/roman_blinds/presentation/roman_blinds_page.dart';
import '../../features/wooden_blinds/presentation/wooden_blinds_page.dart';
import '../../shared/widgets/nikkoo_page_scaffold.dart';
import 'app_routes.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _publicShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'publicShell');
final _adminShellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'adminShell');

/// Application-wide GoRouter provider with public showroom routes and auth/role-guarded admin routes.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    redirect: (context, state) {
      final path = state.uri.path;
      final auth = ref.read(authControllerProvider);

      if (path == AppRoutes.team) {
        return AppRoutes.adminAppointments;
      }

      if (path == AppRoutes.adminLogin) {
        return auth.isAuthenticated ? AppRoutes.admin : null;
      }

      if (path.startsWith(AppRoutes.admin)) {
        if (!auth.isAuthenticated) {
          return AppRoutes.adminLogin;
        }
        final role = auth.user!.role;
        if (path == AppRoutes.adminLeads && !role.canViewLeads) {
          return AppRoutes.admin;
        }
        if (path.startsWith(AppRoutes.adminQuotations) &&
            !role.canViewQuotations) {
          return AppRoutes.admin;
        }
        if (path == AppRoutes.adminOrders && !role.canViewOrders) {
          return AppRoutes.admin;
        }
        if (path == AppRoutes.adminTeam && !role.canViewTeam) {
          return AppRoutes.admin;
        }
        if (path == AppRoutes.adminNotifications && !role.canViewNotifications) {
          return AppRoutes.admin;
        }
        if ((path == AppRoutes.adminAppointments ||
                path.startsWith('${AppRoutes.adminAppointments}/')) &&
            !role.canViewAppointments) {
          return AppRoutes.admin;
        }
      }

      return null;
    },
    errorBuilder: (context, state) => NikkooAppShell(
      currentRoute: state.uri.path,
      child: NikkooPageBody(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: NikkooErrorState(
            title: 'Page not found',
            message: 'We could not find "${state.uri.path}".',
            retryLabel: 'Return Home',
            onRetry: () => context.go(AppRoutes.home),
          ),
        ),
      ),
    ),
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.adminLogin,
        name: 'admin_login',
        builder: (context, state) => const AdminLoginPage(),
      ),
      ShellRoute(
        navigatorKey: _adminShellNavigatorKey,
        builder: (context, state, child) {
          return AdminShell(
            currentRoute: state.uri.path,
            child: child,
          );
        },
        routes: <RouteBase>[
          _adminRoute(AppRoutes.admin, 'admin', const AdminDashboardPage()),
          _adminRoute(AppRoutes.adminLeads, 'admin_leads', const AdminLeadsPage()),
          _adminRoute(
            AppRoutes.adminAppointments,
            'admin_appointments',
            const AdminAppointmentsPage(),
          ),
          GoRoute(
            path: AppRoutes.adminAppointmentVisit,
            name: 'admin_appointment_visit',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: SiteVisitWorkspacePage(appointmentId: id),
              );
            },
          ),
          _adminRoute(
            AppRoutes.adminQuotations,
            'admin_quotations',
            const AdminQuotationsPage(),
          ),
          GoRoute(
            path: AppRoutes.adminQuotationNew,
            name: 'admin_quotation_new',
            pageBuilder: (context, state) {
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: QuotationBuilderPage(
                  initialCustomerId: state.uri.queryParameters['customerId'],
                  initialSiteVisitId: state.uri.queryParameters['siteVisitId'],
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.adminQuotationEdit,
            name: 'admin_quotation_edit',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: QuotationBuilderPage(quotationId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.adminQuotationDetail,
            name: 'admin_quotation_detail',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: QuotationDetailPage(quotationId: id),
              );
            },
          ),
          _adminRoute(AppRoutes.adminTeam, 'admin_team', const AdminTeamPage()),
          _adminRoute(AppRoutes.adminOrders, 'admin_orders', const AdminOrdersPage()),
          _adminRoute(
            AppRoutes.adminNotifications,
            'admin_notifications',
            const AdminNotificationsPage(),
          ),
        ],
      ),
      ShellRoute(
        navigatorKey: _publicShellNavigatorKey,
        builder: (context, state, child) {
          return NikkooAppShell(
            currentRoute: state.uri.path,
            child: child,
          );
        },
        routes: <RouteBase>[
          _pageRoute(AppRoutes.home, 'home', const HomePage()),
          _pageRoute(AppRoutes.catalogue, 'catalogue', const CataloguePage()),
          GoRoute(
            path: AppRoutes.productDetail,
            name: 'product_detail',
            pageBuilder: (context, state) {
              final idOrSlug = state.pathParameters['idOrSlug'] ?? '';
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: NikkooPageBody(
                  child: ProductDetailPage(idOrSlug: idOrSlug),
                ),
              );
            },
          ),
          _pageRoute(AppRoutes.curtains, 'curtains', const CurtainsPage()),
          _pageRoute(AppRoutes.romanBlinds, 'roman_blinds', const RomanBlindsPage()),
          _pageRoute(AppRoutes.pvcBlinds, 'pvc_blinds', const PvcBlindsPage()),
          _pageRoute(AppRoutes.woodenBlinds, 'wooden_blinds', const WoodenBlindsPage()),
          _pageRoute(AppRoutes.projects, 'projects', const ProjectsPage()),
          _pageRoute(AppRoutes.about, 'about', const AboutPage()),
          _pageRoute(AppRoutes.contact, 'contact', const ContactPage()),
          _pageRoute(AppRoutes.booking, 'booking', const BookingPage()),
          GoRoute(
            path: '/book-appointment',
            redirect: (_, _) => AppRoutes.booking,
          ),
        ],
      ),
    ],
  );
});

GoRoute _pageRoute(String path, String name, Widget page) {
  return GoRoute(
    path: path,
    name: name,
    pageBuilder: (context, state) => NoTransitionPage<void>(
      key: state.pageKey,
      child: NikkooPageBody(child: page),
    ),
  );
}

GoRoute _adminRoute(String path, String name, Widget page) {
  return GoRoute(
    path: path,
    name: name,
    pageBuilder: (context, state) => NoTransitionPage<void>(
      key: state.pageKey,
      child: page,
    ),
  );
}
