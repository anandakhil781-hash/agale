import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_form_fields.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';

/// Team Management screen: create, edit, activate/deactivate, assign appointments, and inspect workload.
class AdminTeamPage extends ConsumerStatefulWidget {
  const AdminTeamPage({super.key});

  @override
  ConsumerState<AdminTeamPage> createState() => _AdminTeamPageState();
}

class _AdminTeamPageState extends ConsumerState<AdminTeamPage> {
  bool _loading = true;
  String? _error;
  List<AdminTeamMember> _members = const <AdminTeamMember>[];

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
      final res = await ref.read(adminRepositoryProvider).listTeam(limit: 100);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _members = res.items;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _openCreateOrEditDialog([AdminTeamMember? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _TeamMemberFormDialog(existing: existing),
    );
    if (saved == true) await _load();
  }

  Future<void> _toggleActive(AdminTeamMember member, bool active) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateTeamMember(member.id, isActive: active);
      await _load();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $err')),
      );
    }
  }

  Future<void> _openWorkload(AdminTeamMember member) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _TeamWorkloadDialog(member: member),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canManageTeam =
        ref.watch(authControllerProvider).user?.role.canManageTeam ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Staff & Roles',
          eyebrowColor: NikkooColors.sageGreen,
          title: 'Team Management',
          subtitle: 'Manage staff accounts, roles, account status, and assigned visits.',
          trailing: canManageTeam
              ? NikkooPrimaryButton(
                  label: 'Add Team Member',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: () => _openCreateOrEditDialog(),
                )
              : null,
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading team members...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else
          for (final member in _members)
            Padding(
              padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NikkooSpacing.lg,
                    vertical: NikkooSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(member.fullName, style: textTheme.titleMedium),
                            Text(
                              '${member.email} • ${member.phone} • ${member.role}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openWorkload(member),
                        child: const Text('Assigned Work'),
                      ),
                      if (canManageTeam) ...[
                        IconButton(
                          tooltip: 'Edit team member',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openCreateOrEditDialog(member),
                        ),
                        Switch(
                          value: member.isActive,
                          onChanged: (val) => _toggleActive(member, val),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _TeamMemberFormDialog extends ConsumerStatefulWidget {
  const _TeamMemberFormDialog({this.existing});

  final AdminTeamMember? existing;

  @override
  ConsumerState<_TeamMemberFormDialog> createState() => _TeamMemberFormDialogState();
}

class _TeamMemberFormDialogState extends ConsumerState<_TeamMemberFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final _passwordCtrl = TextEditingController();
  late String _role;
  bool _saving = false;
  String? _error;

  static const List<String> _roles = <String>[
    'SUPER_ADMIN',
    'SALES_MANAGER',
    'OPERATIONS',
    'TEAM_MEMBER',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.fullName ?? '');
    _emailCtrl = TextEditingController(text: widget.existing?.email ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
    _role = widget.existing != null && _roles.contains(widget.existing!.role)
        ? widget.existing!.role
        : 'TEAM_MEMBER';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.existing == null) {
        await repo.createTeamMember(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          password: _passwordCtrl.text,
          role: _role,
        );
      } else {
        await repo.updateTeamMember(
          widget.existing!.id,
          fullName: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          role: _role,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = err.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCreate = widget.existing == null;

    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isCreate ? 'Create Team Member' : 'Edit Team Member',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: NikkooSpacing.md),
                NikkooTextField(
                  label: 'Full Name',
                  controller: _nameCtrl,
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Enter name' : null,
                ),
                const SizedBox(height: NikkooSpacing.md),
                if (isCreate) ...[
                  NikkooTextField(
                    label: 'Work Email',
                    controller: _emailCtrl,
                    validator: (v) =>
                        (v == null || !v.contains('@')) ? 'Enter valid email' : null,
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                ],
                NikkooTextField(
                  label: 'Mobile Number',
                  controller: _phoneCtrl,
                  validator: (v) =>
                      (v == null || v.trim().length < 10) ? 'Enter mobile' : null,
                ),
                const SizedBox(height: NikkooSpacing.md),
                if (isCreate) ...[
                  NikkooTextField(
                    label: 'Initial Password',
                    controller: _passwordCtrl,
                    obscureText: true,
                    validator: (v) =>
                        (v == null || v.length < 8) ? 'Min 8 characters' : null,
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                ],
                NikkooDropdownField<String>(
                  label: 'Role',
                  value: _role,
                  items: [
                    for (final r in _roles)
                      DropdownMenuItem(value: r, child: Text(r)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _role = v);
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: NikkooSpacing.sm),
                  Text(_error!, style: const TextStyle(color: NikkooColors.error)),
                ],
                const SizedBox(height: NikkooSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    NikkooSecondaryButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: NikkooSpacing.sm),
                    NikkooPrimaryButton(
                      label: 'Save',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamWorkloadDialog extends ConsumerStatefulWidget {
  const _TeamWorkloadDialog({required this.member});

  final AdminTeamMember member;

  @override
  ConsumerState<_TeamWorkloadDialog> createState() => _TeamWorkloadDialogState();
}

class _TeamWorkloadDialogState extends ConsumerState<_TeamWorkloadDialog> {
  bool _loading = true;
  String? _error;
  TeamWorkload? _workload;
  List<AdminAppointment> _allAppointments = const <AdminAppointment>[];
  String? _assignAppointmentId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(adminRepositoryProvider);
      final workload = await repo.getTeamWorkload(widget.member.id);
      final appts = await repo.listAppointments(limit: 50);
      if (!mounted) return;
      setState(() {
        _workload = workload;
        _allAppointments =
            appts.items.where((a) => a.assignedToId != widget.member.id).toList();
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _loading = false;
      });
    }
  }

  Future<void> _assign() async {
    if (_assignAppointmentId == null) return;
    setState(() => _loading = true);
    await ref
        .read(adminRepositoryProvider)
        .assignAppointment(_assignAppointmentId!, widget.member.id);
    _assignAppointmentId = null;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: _loading
              ? const NikkooLoadingState(message: 'Loading assigned work...')
              : _error != null
                  ? NikkooErrorState(message: _error!, onRetry: _load)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${widget.member.fullName} — Assigned Work',
                          style: textTheme.headlineSmall,
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        if (_workload!.appointments.isEmpty)
                          const Text('No appointments currently assigned.')
                        else
                          for (final a in _workload!.appointments)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${a.bookingReference} (${a.status})'),
                              subtitle: Text(
                                '${a.scheduledDate} • ${a.timeSlot} • ${a.propertyLocation}',
                              ),
                            ),
                        if (_allAppointments.isNotEmpty) ...[
                          const Divider(height: NikkooSpacing.lg),
                          Text('Assign Appointment', style: textTheme.titleMedium),
                          const SizedBox(height: NikkooSpacing.xs),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _assignAppointmentId,
                                  isExpanded: true,
                                  hint: const Text('Select appointment'),
                                  items: [
                                    for (final a in _allAppointments)
                                      DropdownMenuItem(
                                        value: a.id,
                                        child: Text(
                                          '${a.bookingReference} • ${a.scheduledDate}',
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _assignAppointmentId = v),
                                ),
                              ),
                              const SizedBox(width: NikkooSpacing.sm),
                              NikkooSecondaryButton(
                                label: 'Assign',
                                onPressed: _assignAppointmentId == null ? null : _assign,
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: NikkooSpacing.lg),
                        Align(
                          alignment: Alignment.centerRight,
                          child: NikkooPrimaryButton(
                            label: 'Done',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
