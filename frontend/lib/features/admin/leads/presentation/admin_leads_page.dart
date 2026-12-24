import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_form_fields.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../../shared/services/external_link_service.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';

/// Lead Management screen with search, filtering, sorting, customer history, and internal notes.
class AdminLeadsPage extends ConsumerStatefulWidget {
  const AdminLeadsPage({super.key});

  @override
  ConsumerState<AdminLeadsPage> createState() => _AdminLeadsPageState();
}

class _AdminLeadsPageState extends ConsumerState<AdminLeadsPage> {
  static const List<String> _statuses = <String>[
    'All',
    'NEW',
    'CONTACTED',
    'CONSULTATION_BOOKED',
    'VISITED',
    'QUOTED',
    'WON',
    'LOST',
  ];

  String _selectedStatus = 'All';
  String _search = '';
  String _sortKey = 'createdAt:desc';
  int _page = 1;
  bool _loading = true;
  String? _error;
  PaginatedAdminList<AdminLead>? _data;

  @override
  void initState() {
    super.initState();
    _loadLeads();
  }

  Future<void> _loadLeads() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final parts = _sortKey.split(':');
    try {
      final result = await ref.read(adminRepositoryProvider).listLeads(
            page: _page,
            limit: 15,
            status: _selectedStatus == 'All' ? null : _selectedStatus,
            search: _search,
            sortBy: parts[0],
            sortOrder: parts[1],
          );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _data = result;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _openLeadDetail(AdminLead lead) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _LeadDetailDialog(leadId: lead.id),
    );
    if (updated == true) {
      await _loadLeads();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'CRM Pipeline',
          eyebrowColor: NikkooColors.butterYellow,
          title: 'Lead Management',
          subtitle: 'Search, filter, sort, and inspect customer consultation history.',
          trailing: NikkooSecondaryButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: _loadLeads,
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        Wrap(
          spacing: NikkooSpacing.md,
          runSpacing: NikkooSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 320,
              child: NikkooTextField(
                label: 'Search Customer',
                hintText: 'Name or mobile...',
                prefixIcon: const Icon(Icons.search_rounded),
                onChanged: (v) {
                  _search = v;
                  _page = 1;
                  _loadLeads();
                },
              ),
            ),
            SizedBox(
              width: 220,
              child: NikkooDropdownField<String>(
                label: 'Sort By',
                value: _sortKey,
                items: const [
                  DropdownMenuItem(value: 'createdAt:desc', child: Text('Newest First')),
                  DropdownMenuItem(value: 'createdAt:asc', child: Text('Oldest First')),
                  DropdownMenuItem(
                    value: 'estimatedBudgetMinor:desc',
                    child: Text('Budget High–Low'),
                  ),
                  DropdownMenuItem(value: 'status:asc', child: Text('Status A–Z')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    _sortKey = v;
                    _page = 1;
                    _loadLeads();
                  }
                },
              ),
            ),
          ],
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
                selectedColor: NikkooColors.pastelPink,
                backgroundColor: NikkooColors.softCream,
                side: const BorderSide(color: NikkooColors.border),
                onSelected: (_) {
                  _selectedStatus = status;
                  _page = 1;
                  _loadLeads();
                },
              ),
          ],
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading leads...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _loadLeads)
        else if (_data == null || _data!.items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(NikkooSpacing.xl),
              child: Text('No leads match the current filters.'),
            ),
          )
        else ...[
          for (final lead in _data!.items)
            Padding(
              padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: NikkooSpacing.lg,
                    vertical: NikkooSpacing.xs,
                  ),
                  title: Text(
                    lead.customerName ?? 'Customer ${lead.customerId}',
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Source: ${lead.source} • Status: ${lead.status}'
                    '${lead.notes != null && lead.notes!.isNotEmpty ? ' • "${lead.notes}"' : ''}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openLeadDetail(lead),
                ),
              ),
            ),
          const SizedBox(height: NikkooSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Page ${_data!.meta.page} of ${_data!.meta.totalPages} (${_data!.meta.total} total)',
                style: textTheme.bodySmall,
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: _page > 1
                        ? () {
                            _page -= 1;
                            _loadLeads();
                          }
                        : null,
                    child: const Text('Previous'),
                  ),
                  TextButton(
                    onPressed: _page < _data!.meta.totalPages
                        ? () {
                            _page += 1;
                            _loadLeads();
                          }
                        : null,
                    child: const Text('Next'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LeadDetailDialog extends ConsumerStatefulWidget {
  const _LeadDetailDialog({required this.leadId});

  final String leadId;

  @override
  ConsumerState<_LeadDetailDialog> createState() => _LeadDetailDialogState();
}

class _LeadDetailDialogState extends ConsumerState<_LeadDetailDialog> {
  static const List<String> _leadStatuses = <String>[
    'NEW',
    'CONTACTED',
    'CONSULTATION_BOOKED',
    'VISITED',
    'QUOTED',
    'WON',
    'LOST',
  ];

  bool _loading = true;
  bool _saving = false;
  String? _error;
  AdminLeadDetail? _detail;
  String _status = 'NEW';
  bool _whatsappOptIn = false;
  bool _emailOptIn = false;
  String _preferredChannel = 'WHATSAPP';
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final detail =
          await ref.read(adminRepositoryProvider).getLeadDetail(widget.leadId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _status = detail.lead.status;
        _whatsappOptIn = detail.customer.whatsappOptIn;
        _emailOptIn = detail.customer.emailOptIn;
        _preferredChannel = detail.customer.preferredChannel;
        _notesController.text = detail.lead.notes ?? '';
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

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      await repo.updateLead(
        widget.leadId,
        status: _status,
        notes: _notesController.text.trim(),
      );
      if (_detail != null) {
        await repo.updateCustomerPreferences(
          _detail!.customer.id,
          whatsappOptIn: _whatsappOptIn,
          emailOptIn: _emailOptIn,
          preferredChannel: _preferredChannel,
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
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: _loading
              ? const NikkooLoadingState(message: 'Loading customer history...')
              : _error != null && _detail == null
                  ? NikkooErrorState(message: _error!, onRetry: _load)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_detail!.customer.fullName, style: textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        Text(
                          '${_detail!.customer.phone} • ${_detail!.customer.city ?? ''}',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: NikkooSpacing.lg),
                        NikkooDropdownField<String>(
                          label: 'Lead Status',
                          value: _status,
                          items: [
                            for (final s in _leadStatuses)
                              DropdownMenuItem(value: s, child: Text(s)),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _status = v);
                          },
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        NikkooTextField(
                          label: 'Internal Notes',
                          controller: _notesController,
                          maxLines: 3,
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        Text('Communication Consent & Preferences',
                            style: textTheme.titleMedium),
                        Material(
                          color: Colors.transparent,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('WhatsApp Opt-In'),
                            value: _whatsappOptIn,
                            onChanged: (v) => setState(() => _whatsappOptIn = v),
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Email Opt-In'),
                            value: _emailOptIn,
                            onChanged: (v) => setState(() => _emailOptIn = v),
                          ),
                        ),
                        NikkooDropdownField<String>(
                          label: 'Preferred Channel',
                          value: _preferredChannel,
                          items: const [
                            DropdownMenuItem(value: 'WHATSAPP', child: Text('WhatsApp')),
                            DropdownMenuItem(value: 'EMAIL', child: Text('Email')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _preferredChannel = v);
                          },
                        ),
                        if (_detail!.customer.mapDirectionsUrl != null) ...[
                          const SizedBox(height: NikkooSpacing.sm),
                          NikkooSecondaryButton(
                            label: 'Map Directions to Address',
                            icon: Icons.directions_outlined,
                            onPressed: () => ref
                                .read(externalLinkServiceProvider)
                                .openExternalUrl(_detail!.customer.mapDirectionsUrl!),
                          ),
                        ],
                        const SizedBox(height: NikkooSpacing.lg),
                        Text('Customer History', style: textTheme.titleMedium),
                        const SizedBox(height: NikkooSpacing.xs),
                        Text(
                          'Appointments: ${_detail!.appointments.length} • Quotations: ${_detail!.quotationCount} • Orders: ${_detail!.orderCount}',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: NikkooSpacing.xs),
                        for (final appt in _detail!.appointments)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text('${appt.bookingReference} (${appt.status})'),
                            subtitle: Text('${appt.scheduledDate} • ${appt.timeSlot}'),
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
                              label: 'Close',
                              onPressed: () => Navigator.of(context).pop(false),
                            ),
                            const SizedBox(width: NikkooSpacing.sm),
                            NikkooPrimaryButton(
                              label: 'Save Changes',
                              isLoading: _saving,
                              onPressed: _save,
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
