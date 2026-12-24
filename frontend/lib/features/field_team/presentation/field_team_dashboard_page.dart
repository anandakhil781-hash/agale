import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_loading_state.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../admin/models/admin_models.dart';
import '../models/field_visit_models.dart';
import '../services/field_visit_repository.dart';

enum _FieldTab {
  today('Today'),
  upcoming('Upcoming'),
  pending('Pending Updates'),
  completed('Completed');

  const _FieldTab(this.label);
  final String label;
}

/// Field Team Member Dashboard displaying today's, upcoming, completed, and pending visit updates.
class FieldTeamDashboardPage extends ConsumerStatefulWidget {
  const FieldTeamDashboardPage({super.key});

  @override
  ConsumerState<FieldTeamDashboardPage> createState() =>
      _FieldTeamDashboardPageState();
}

class _FieldTeamDashboardPageState extends ConsumerState<FieldTeamDashboardPage> {
  _FieldTab _activeTab = _FieldTab.today;
  bool _loading = true;
  String? _error;
  FieldDashboardData? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(fieldVisitRepositoryProvider).getDashboard();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _data = data;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  List<AdminAppointment> _itemsForTab(FieldDashboardData d) {
    return switch (_activeTab) {
      _FieldTab.today => d.todaysAppointments,
      _FieldTab.upcoming => d.upcomingAppointments,
      _FieldTab.pending => d.pendingVisitUpdates,
      _FieldTab.completed => d.completedAppointments,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Field Operations',
          eyebrowColor: NikkooColors.sageGreen,
          title: 'My Site Visits & Appointments',
          subtitle: 'View your assigned home visits, record measurements, and complete site updates.',
          trailing: NikkooSecondaryButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ),
        const SizedBox(height: NikkooSpacing.xl),
        if (_loading)
          const NikkooLoadingState(message: 'Loading assigned visits...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else if (_data != null) ...[
          NikkooResponsiveGrid(
            maxColumns: 4,
            spacing: NikkooSpacing.md,
            children: [
              _FieldKpiCard(
                label: "Today's Appointments",
                value: '${_data!.todaysCount}',
                color: NikkooColors.pastelPink,
                onTap: () => setState(() => _activeTab = _FieldTab.today),
              ),
              _FieldKpiCard(
                label: 'Upcoming Appointments',
                value: '${_data!.upcomingCount}',
                color: NikkooColors.softSkyBlue,
                onTap: () => setState(() => _activeTab = _FieldTab.upcoming),
              ),
              _FieldKpiCard(
                label: 'Completed Appointments',
                value: '${_data!.completedCount}',
                color: NikkooColors.sageGreen,
                onTap: () => setState(() => _activeTab = _FieldTab.completed),
              ),
              _FieldKpiCard(
                label: 'Pending Visit Updates',
                value: '${_data!.pendingUpdatesCount}',
                color: NikkooColors.butterYellow,
                onTap: () => setState(() => _activeTab = _FieldTab.pending),
              ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.xl),
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final tab in _FieldTab.values)
                ChoiceChip(
                  label: Text(tab.label),
                  selected: _activeTab == tab,
                  selectedColor: NikkooColors.pastelPink,
                  backgroundColor: NikkooColors.softCream,
                  side: const BorderSide(color: NikkooColors.border),
                  onSelected: (_) => setState(() => _activeTab = tab),
                ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.lg),
          if (_itemsForTab(_data!).isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(NikkooSpacing.xl),
                child: Text('No appointments in this view.'),
              ),
            )
          else
            for (final appt in _itemsForTab(_data!))
              Padding(
                padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: NikkooSpacing.lg,
                      vertical: NikkooSpacing.sm,
                    ),
                    title: Text(
                      '${appt.customerName ?? 'Customer'} • ${appt.bookingReference}',
                      style: textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      '${appt.scheduledDate} • ${appt.timeSlot}\n'
                      '${appt.propertyLocation} • ${appt.productInterests.join(', ')} • Status: ${appt.status}',
                    ),
                    isThreeLine: true,
                    trailing: NikkooPrimaryButton(
                      label: appt.siteVisitStatus == 'SUBMITTED'
                          ? 'View Visit'
                          : 'Open Visit',
                      onPressed: () async {
                        await context.push(
                          AppRoutes.adminAppointmentVisitPath(appt.id),
                        );
                        await _load();
                      },
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _FieldKpiCard extends StatelessWidget {
  const _FieldKpiCard({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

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
                width: 36,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(NikkooRadii.pill),
                ),
              ),
              const SizedBox(height: NikkooSpacing.md),
              Text(value, style: textTheme.displayMedium),
              const SizedBox(height: 4),
              Text(label, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
