import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_form_fields.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../../shared/services/external_link_service.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../models/admin_models.dart';
import '../../notifications/services/notification_repository.dart';
import '../../services/admin_repository.dart';

/// Appointment Management with Calendar View, List View, Confirm/Reschedule/Cancel, and Team Assignment.
class AdminAppointmentsPage extends ConsumerStatefulWidget {
  const AdminAppointmentsPage({super.key});

  @override
  ConsumerState<AdminAppointmentsPage> createState() =>
      _AdminAppointmentsPageState();
}

class _AdminAppointmentsPageState extends ConsumerState<AdminAppointmentsPage> {
  static const List<String> _statuses = <String>[
    'All',
    'REQUESTED',
    'CONFIRMED',
    'ASSIGNED',
    'RESCHEDULED',
    'COMPLETED',
    'CANCELLED',
  ];

  bool _calendarMode = true;
  String _selectedStatus = 'All';
  String? _selectedCalendarDate;
  bool _loading = true;
  String? _error;
  List<AdminAppointment> _appointments = const <AdminAppointment>[];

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
      final result = await ref.read(adminRepositoryProvider).listAppointments(
            limit: 100,
            status: _selectedStatus == 'All' ? null : _selectedStatus,
          );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _appointments = result.items;
        if (_appointments.isNotEmpty && _selectedCalendarDate == null) {
          _selectedCalendarDate = _appointments.first.scheduledDate;
        }
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _openDetail(AdminAppointment appt) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _AppointmentDetailDialog(appointment: appt),
    );
    if (changed == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canManage =
        ref.watch(authControllerProvider).user?.role.canManageAppointments ?? false;

    final grouped = <String, List<AdminAppointment>>{};
    for (final a in _appointments) {
      grouped.putIfAbsent(a.scheduledDate, () => <AdminAppointment>[]).add(a);
    }
    final sortedDates = grouped.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Consultations',
          eyebrowColor: NikkooColors.softSkyBlue,
          title: canManage ? 'Appointment Calendar & Management' : 'My Assigned Appointments',
          subtitle: canManage
              ? 'Confirm, reschedule, cancel, and assign home visits to field team members.'
              : 'View and update your assigned consultation appointments.',
          trailing: Wrap(
            spacing: NikkooSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Calendar View'),
                selected: _calendarMode,
                selectedColor: NikkooColors.pastelPink,
                onSelected: (_) => setState(() => _calendarMode = true),
              ),
              ChoiceChip(
                label: const Text('List View'),
                selected: !_calendarMode,
                selectedColor: NikkooColors.pastelPink,
                onSelected: (_) => setState(() => _calendarMode = false),
              ),
            ],
          ),
        ),
        const SizedBox(height: NikkooSpacing.md),
        Wrap(
          spacing: NikkooSpacing.xs,
          runSpacing: NikkooSpacing.xs,
          children: [
            for (final status in _statuses)
              ChoiceChip(
                label: Text(status),
                selected: _selectedStatus == status,
                selectedColor: NikkooColors.lavender,
                backgroundColor: NikkooColors.softCream,
                side: const BorderSide(color: NikkooColors.border),
                onSelected: (_) {
                  _selectedStatus = status;
                  _load();
                },
              ),
          ],
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading appointments...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else if (_appointments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(NikkooSpacing.xl),
              child: Text('No appointments found for the selected filter.'),
            ),
          )
        else if (_calendarMode) ...[
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final date in sortedDates)
                ChoiceChip(
                  label: Text('$date (${grouped[date]!.length})'),
                  selected: _selectedCalendarDate == date,
                  selectedColor: NikkooColors.sageGreen,
                  backgroundColor: NikkooColors.softCream,
                  onSelected: (_) => setState(() => _selectedCalendarDate = date),
                ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          for (final appt
              in grouped[_selectedCalendarDate ?? sortedDates.first] ??
                  const <AdminAppointment>[])
            _AppointmentCard(
              appointment: appt,
              textTheme: textTheme,
              onTap: () => _openDetail(appt),
            ),
        ] else ...[
          for (final appt in _appointments)
            _AppointmentCard(
              appointment: appt,
              textTheme: textTheme,
              onTap: () => _openDetail(appt),
            ),
        ],
      ],
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.textTheme,
    required this.onTap,
  });

  final AdminAppointment appointment;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: NikkooSpacing.lg,
            vertical: NikkooSpacing.xs,
          ),
          title: Text(
            '${appointment.bookingReference} • ${appointment.customerName ?? 'Customer'}',
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            '${appointment.scheduledDate} • ${appointment.timeSlot} • ${appointment.propertyLocation} (${appointment.status})',
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _AppointmentDetailDialog extends ConsumerStatefulWidget {
  const _AppointmentDetailDialog({required this.appointment});

  final AdminAppointment appointment;

  @override
  ConsumerState<_AppointmentDetailDialog> createState() =>
      _AppointmentDetailDialogState();
}

class _AppointmentDetailDialogState extends ConsumerState<_AppointmentDetailDialog> {
  static const List<String> _slots = <String>[
    'Morning (10:00 AM - 12:30 PM)',
    'Afternoon (1:30 PM - 4:00 PM)',
    'Evening (4:30 PM - 7:00 PM)',
  ];

  bool _busy = false;
  String? _error;
  List<AdminTeamMember> _team = const <AdminTeamMember>[];
  String? _selectedAssigneeId;
  late String _rescheduleDate;
  late String _rescheduleSlot;

  @override
  void initState() {
    super.initState();
    _selectedAssigneeId = widget.appointment.assignedToId;
    _rescheduleDate = widget.appointment.scheduledDate;
    _rescheduleSlot = _slots.contains(widget.appointment.timeSlot)
        ? widget.appointment.timeSlot
        : _slots.first;
    _loadTeamIfAllowed();
  }

  Future<void> _loadTeamIfAllowed() async {
    final canManage =
        ref.read(authControllerProvider).user?.role.canManageAppointments ?? false;
    if (!canManage) return;
    try {
      final res = await ref.read(adminRepositoryProvider).listTeam(isActive: true);
      if (mounted) setState(() => _team = res.items);
    } catch (_) {
      // Ignore if role cannot view full team
    }
  }

  Future<void> _updateStatus(String status, {bool withSchedule = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminRepositoryProvider).updateAppointmentStatus(
            widget.appointment.id,
            status: status,
            scheduledDate: withSchedule ? _rescheduleDate : null,
            timeSlot: withSchedule ? _rescheduleSlot : null,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _assignMember() async {
    if (_selectedAssigneeId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .assignAppointment(widget.appointment.id, _selectedAssigneeId!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a = widget.appointment;
    final canManage =
        ref.watch(authControllerProvider).user?.role.canManageAppointments ?? false;

    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(a.bookingReference, style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('Status: ${a.status} • ${a.scheduledDate} • ${a.timeSlot}'),
              const Divider(height: NikkooSpacing.lg),
              Text('Customer: ${a.customerName ?? a.customerId}', style: textTheme.titleMedium),
              Text('Location: ${a.propertyLocation}'),
              Text('Address: ${a.address}'),
              Text('Property: ${a.propertyType} • ${a.homeStage} • ${a.roomCount} rooms'),
              Text('Interests: ${a.productInterests.join(', ')}'),
              if (a.customerNotes != null && a.customerNotes!.isNotEmpty)
                Text('Customer Notes: ${a.customerNotes}'),
              if (canManage) ...[
                const Divider(height: NikkooSpacing.lg),
                Text('Assign Team Member', style: textTheme.titleMedium),
                const SizedBox(height: NikkooSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _team.any((t) => t.id == _selectedAssigneeId)
                            ? _selectedAssigneeId
                            : null,
                        isExpanded: true,
                        hint: const Text('Select team member'),
                        items: [
                          for (final m in _team)
                            DropdownMenuItem(
                              value: m.id,
                              child: Text('${m.fullName} (${m.role})'),
                            ),
                        ],
                        onChanged: (v) => setState(() => _selectedAssigneeId = v),
                      ),
                    ),
                    const SizedBox(width: NikkooSpacing.sm),
                    NikkooSecondaryButton(
                      label: 'Assign',
                      onPressed: _busy || _selectedAssigneeId == null ? null : _assignMember,
                    ),
                  ],
                ),
                const SizedBox(height: NikkooSpacing.md),
                Text('Reschedule Slot', style: textTheme.titleMedium),
                const SizedBox(height: NikkooSpacing.xs),
                NikkooDropdownField<String>(
                  label: 'New Time Slot',
                  value: _rescheduleSlot,
                  items: [
                    for (final s in _slots)
                      DropdownMenuItem(value: s, child: Text(s)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _rescheduleSlot = v);
                  },
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: NikkooSpacing.sm),
                Text(_error!, style: const TextStyle(color: NikkooColors.error)),
              ],
              const SizedBox(height: NikkooSpacing.lg),
              Wrap(
                spacing: NikkooSpacing.sm,
                runSpacing: NikkooSpacing.sm,
                children: [
                  if (canManage) ...[
                    NikkooPrimaryButton(
                      label: 'Confirm',
                      isLoading: _busy,
                      onPressed: () => _updateStatus('CONFIRMED'),
                    ),
                    NikkooSecondaryButton(
                      label: 'Reschedule',
                      onPressed: _busy
                          ? null
                          : () => _updateStatus('RESCHEDULED', withSchedule: true),
                    ),
                    NikkooSecondaryButton(
                      label: 'Cancel Appointment',
                      onPressed: _busy ? null : () => _updateStatus('CANCELLED'),
                    ),
                  ] else
                    NikkooPrimaryButton(
                      label: 'Mark Visit Completed',
                      isLoading: _busy,
                      onPressed: () => _updateStatus('COMPLETED'),
                    ),
                  NikkooSecondaryButton(
                    label: 'Open Site Visit',
                    icon: Icons.straighten_rounded,
                    onPressed: () {
                      Navigator.of(context).pop(false);
                      context.push(AppRoutes.adminAppointmentVisitPath(a.id));
                    },
                  ),
                  if (a.mapDirectionsUrl != null)
                    NikkooSecondaryButton(
                      label: 'Map Directions',
                      icon: Icons.directions_outlined,
                      onPressed: () => ref
                          .read(externalLinkServiceProvider)
                          .openExternalUrl(a.mapDirectionsUrl!),
                    ),
                  NikkooSecondaryButton(
                    label: 'Add to Calendar',
                    icon: Icons.event_available_outlined,
                    onPressed: () async {
                      try {
                        final links = await ref
                            .read(notificationRepositoryProvider)
                            .getAppointmentCalendarLinks(a.id);
                        await ref
                            .read(externalLinkServiceProvider)
                            .openExternalUrl(links.googleCalendarUrl);
                      } catch (err) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Calendar error: $err')),
                        );
                      }
                    },
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
