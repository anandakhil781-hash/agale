import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../../shared/services/analytics_service.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../field_team/presentation/field_team_dashboard_page.dart';
import '../../services/admin_repository.dart';

/// Admin Overview screen rendering Field Team Dashboard for field staff or 8-KPI overview for management.
class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authControllerProvider).user?.role;
    if (role?.isFieldMemberOnly == true) {
      return const FieldTeamDashboardPage();
    }
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final analyticsAsync = ref.watch(analyticsSummaryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Operations Overview',
          eyebrowColor: NikkooColors.pastelPink,
          title: 'Nikkoo Business Dashboard',
          subtitle: role?.isFieldMemberOnly == true
              ? 'Showing your assigned appointments and completed site visits.'
              : 'Live operational metrics across leads, consultations, quotations, and orders.',
          trailing: NikkooSecondaryButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: () {
              ref.invalidate(dashboardSummaryProvider);
              ref.invalidate(analyticsSummaryProvider);
            },
          ),
        ),
        const SizedBox(height: NikkooSpacing.xl),
        summaryAsync.when(
          loading: () => const NikkooLoadingState(message: 'Loading live metrics...'),
          error: (err, _) => NikkooErrorState(
            message: err.toString(),
            onRetry: () => ref.invalidate(dashboardSummaryProvider),
          ),
          data: (s) => NikkooResponsiveGrid(
            maxColumns: 4,
            spacing: NikkooSpacing.md,
            children: [
              _KpiCard(
                label: 'Total Leads',
                value: '${s.totalLeads}',
                color: NikkooColors.pastelPink,
                icon: Icons.people_outline_rounded,
                onTap: role?.canViewLeads == true
                    ? () => context.go(AppRoutes.adminLeads)
                    : null,
              ),
              _KpiCard(
                label: 'New Enquiries',
                value: '${s.newEnquiries}',
                color: NikkooColors.butterYellow,
                icon: Icons.mark_email_unread_outlined,
                onTap: role?.canViewLeads == true
                    ? () => context.go(AppRoutes.adminLeads)
                    : null,
              ),
              _KpiCard(
                label: 'Upcoming Appointments',
                value: '${s.upcomingAppointments}',
                color: NikkooColors.softSkyBlue,
                icon: Icons.calendar_today_rounded,
                onTap: role?.canViewAppointments == true
                    ? () => context.go(AppRoutes.adminAppointments)
                    : null,
              ),
              _KpiCard(
                label: 'Completed Visits',
                value: '${s.completedVisits}',
                color: NikkooColors.sageGreen,
                icon: Icons.fact_check_outlined,
                onTap: role?.canViewAppointments == true
                    ? () => context.go(AppRoutes.adminAppointments)
                    : null,
              ),
              _KpiCard(
                label: 'Pending Quotations',
                value: '${s.pendingQuotations}',
                color: NikkooColors.lavender,
                icon: Icons.request_quote_outlined,
                onTap: role?.canViewQuotations == true
                    ? () => context.go(AppRoutes.adminQuotations)
                    : null,
              ),
              _KpiCard(
                label: 'Approved Quotations',
                value: '${s.approvedQuotations}',
                color: NikkooColors.sageGreen,
                icon: Icons.verified_outlined,
                onTap: role?.canViewQuotations == true
                    ? () => context.go(AppRoutes.adminQuotations)
                    : null,
              ),
              _KpiCard(
                label: 'Active Orders',
                value: '${s.activeOrders}',
                color: NikkooColors.lightPeach,
                icon: Icons.inventory_2_outlined,
                onTap: role?.canViewOrders == true
                    ? () => context.go(AppRoutes.adminOrders)
                    : null,
              ),
              _KpiCard(
                label: 'Pending Installations',
                value: '${s.pendingInstallations}',
                color: NikkooColors.pastelPink,
                icon: Icons.handyman_outlined,
                onTap: role?.canViewOrders == true
                    ? () => context.go(AppRoutes.adminOrders)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: NikkooSpacing.xl),
        Text(
          'Website Traffic & Booking Conversion (Last 30 Days)',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: NikkooSpacing.md),
        analyticsAsync.when(
          loading: () => const NikkooLoadingState(message: 'Loading web analytics...'),
          error: (err, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.md),
              child: Text('Analytics summary unavailable: $err'),
            ),
          ),
          data: (a) => NikkooResponsiveGrid(
            maxColumns: 3,
            spacing: NikkooSpacing.md,
            children: [
              _KpiCard(
                label: 'Website Visits',
                value: '${a.websiteVisits}',
                color: NikkooColors.softSkyBlue,
                icon: Icons.visibility_outlined,
              ),
              _KpiCard(
                label: 'Category Views',
                value: '${a.categoryViews}',
                color: NikkooColors.lavender,
                icon: Icons.category_outlined,
              ),
              _KpiCard(
                label: 'WhatsApp Clicks',
                value: '${a.whatsappClicks}',
                color: NikkooColors.sageGreen,
                icon: Icons.chat_outlined,
              ),
              _KpiCard(
                label: 'Booking Form Starts',
                value: '${a.bookingFormStarts}',
                color: NikkooColors.butterYellow,
                icon: Icons.edit_note_rounded,
              ),
              _KpiCard(
                label: 'Booking Submissions',
                value: '${a.bookingSubmissions}',
                color: NikkooColors.lightPeach,
                icon: Icons.check_circle_outline_rounded,
              ),
              _KpiCard(
                label: 'Booking Conversion Rate',
                value: '${a.bookingConversionRatePercent.toStringAsFixed(1)}%',
                color: NikkooColors.pastelPink,
                icon: Icons.trending_up_rounded,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(NikkooSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(NikkooSpacing.xs + 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(NikkooRadii.sm),
                ),
                child: Icon(icon, size: 20, color: NikkooColors.charcoal),
              ),
              const SizedBox(height: NikkooSpacing.md),
              Text(value, style: textTheme.displayMedium),
              const SizedBox(height: NikkooSpacing.xxs),
              Text(
                label,
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
