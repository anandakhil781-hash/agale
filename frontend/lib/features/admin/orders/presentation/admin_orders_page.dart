import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/nikkoo_spacing.dart';
import '../../../../core/theme/nikkoo_colors.dart';
import '../../../../core/widgets/nikkoo_buttons.dart';
import '../../../../core/widgets/nikkoo_error_state.dart';
import '../../../../core/widgets/nikkoo_form_fields.dart';
import '../../../../core/widgets/nikkoo_loading_state.dart';
import '../../../../core/widgets/nikkoo_section_heading.dart';
import '../../../auth/models/auth_models.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../models/admin_models.dart';
import '../../quotations/models/quotation_models.dart';
import '../../services/admin_repository.dart';

/// Full Order Management screen with 11-stage journey tracker, advance/balance payments, installation scheduling & handover.
class AdminOrdersPage extends ConsumerStatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  ConsumerState<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends ConsumerState<AdminOrdersPage> {
  static const List<String> _orderStatuses = <String>[
    'CONFIRMED',
    'PRODUCTION',
    'FABRIC_ORDERED',
    'STITCHING',
    'QUALITY_CHECK',
    'READY_FOR_INSTALL',
    'INSTALLATION_SCHEDULED',
    'INSTALLATION_COMPLETED',
    'INSTALLED',
    'COMPLETED',
    'CLOSED',
    'CANCELLED',
  ];

  static const List<String> _journeyStages = <String>[
    'New enquiry',
    'Appointment',
    'Site visit',
    'Measurement',
    'Quotation',
    'Approval',
    'Confirmed',
    'Production',
    'Installation scheduled',
    'Installation completed',
    'Closed',
  ];

  bool _loading = true;
  String? _error;
  List<AdminOrder> _orders = const <AdminOrder>[];
  List<AdminTeamMember> _team = const <AdminTeamMember>[];
  final Map<String, List<AdminPaymentRecord>> _paymentsByOrder =
      <String, List<AdminPaymentRecord>>{};
  final Set<String> _expandedPayments = <String>{};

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
      final repo = ref.read(adminRepositoryProvider);
      final role = ref.read(authControllerProvider).user?.role;
      final res = await repo.listOrders();
      List<AdminTeamMember> team = const <AdminTeamMember>[];
      if (role?.canViewTeam == true) {
        try {
          team = (await repo.listTeam(isActive: true)).items;
        } catch (_) {
          // Optional for installers
        }
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _orders = res.items;
        _team = team;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  int _journeyStageIndex(String status) {
    switch (status) {
      case 'CONFIRMED':
        return 6;
      case 'PRODUCTION':
      case 'FABRIC_ORDERED':
      case 'STITCHING':
      case 'QUALITY_CHECK':
      case 'READY_FOR_INSTALL':
        return 7;
      case 'INSTALLATION_SCHEDULED':
        return 8;
      case 'INSTALLATION_COMPLETED':
      case 'INSTALLED':
        return 9;
      case 'CLOSED':
      case 'COMPLETED':
        return 10;
      default:
        return 6;
    }
  }

  Future<void> _updateStatus(
    AdminOrder order, {
    required String status,
    String? installerId,
    String? installationDate,
    String? handoverReceivedBy,
    String? handoverNotes,
  }) async {
    try {
      await ref.read(adminRepositoryProvider).updateOrderStatus(
            order.id,
            status: status,
            installerId: installerId,
            installationDate: installationDate,
            handoverReceivedBy: handoverReceivedBy,
            handoverNotes: handoverNotes,
          );
      await _load();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order update failed: $err')),
      );
    }
  }

  Future<void> _togglePayments(String orderId) async {
    if (_expandedPayments.contains(orderId)) {
      setState(() => _expandedPayments.remove(orderId));
      return;
    }
    try {
      final list =
          await ref.read(adminRepositoryProvider).listOrderPayments(orderId);
      if (!mounted) return;
      setState(() {
        _paymentsByOrder[orderId] = list;
        _expandedPayments.add(orderId);
      });
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load payments: $err')),
      );
    }
  }

  Future<void> _openPaymentDialog(AdminOrder order) async {
    final result = await showDialog<({int amountMinor, String method, String reference, String notes})>(
      context: context,
      builder: (ctx) => _RecordPaymentDialog(order: order),
    );
    if (result == null || result.amountMinor <= 0) return;

    try {
      await ref.read(adminRepositoryProvider).recordOrderPayment(
            order.id,
            amountMinor: result.amountMinor,
            method: result.method,
            reference: result.reference,
            notes: result.notes,
          );
      if (_expandedPayments.contains(order.id)) {
        final list =
            await ref.read(adminRepositoryProvider).listOrderPayments(order.id);
        _paymentsByOrder[order.id] = list;
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recorded payment of ${QuotationMoney.formatMinor(result.amountMinor)}',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: $err')),
      );
    }
  }

  Future<void> _openScheduleInstallDialog(AdminOrder order) async {
    final result = await showDialog<({String date, String? installerId})>(
      context: context,
      builder: (ctx) => _ScheduleInstallDialog(order: order, team: _team),
    );
    if (result == null ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(result.date)) {
      return;
    }
    await _updateStatus(
      order,
      status: 'INSTALLATION_SCHEDULED',
      installerId: result.installerId,
      installationDate: result.date,
    );
  }

  Future<void> _openHandoverDialog(AdminOrder order) async {
    final result = await showDialog<({String receivedBy, String notes})>(
      context: context,
      builder: (ctx) => _HandoverDialog(order: order),
    );
    if (result == null || result.receivedBy.isEmpty) return;
    await _updateStatus(
      order,
      status: 'CLOSED',
      handoverReceivedBy: result.receivedBy,
      handoverNotes: result.notes.isEmpty ? null : result.notes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(authControllerProvider).user;
    final role = user?.role ?? StaffRole.operations;
    final canManageOrders = role.canManageOrders;
    final canRecordPayments =
        role == StaffRole.superAdmin ||
        role == StaffRole.operations ||
        role == StaffRole.salesManager;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Production, Payments & Installations',
          eyebrowColor: NikkooColors.lightPeach,
          title: 'Order Management',
          subtitle:
              'Track advance payments, remaining balances, production stages, installation scheduling, and customer handover.',
          trailing: NikkooSecondaryButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading orders...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else if (_orders.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(NikkooSpacing.xl),
              child: Text(
                'No active orders yet. Approve a quotation and convert it to an order to begin tracking.',
              ),
            ),
          )
        else
          for (final order in _orders)
            Padding(
              padding: const EdgeInsets.only(bottom: NikkooSpacing.md),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(NikkooSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: NikkooSpacing.sm,
                                  runSpacing: NikkooSpacing.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      order.orderNumber,
                                      style: textTheme.titleLarge,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: NikkooSpacing.sm,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: order.status == 'CLOSED'
                                            ? NikkooColors.sageGreen
                                            : NikkooColors.lightPeach,
                                        borderRadius: BorderRadius.circular(
                                          NikkooRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        order.status,
                                        style: textTheme.labelMedium,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Total: ${QuotationMoney.formatMinor(order.totalMinor)} • '
                                  'Paid: ${QuotationMoney.formatMinor(order.paidMinor)} • '
                                  'Remaining Balance: ${QuotationMoney.formatMinor(order.remainingBalanceMinor)}',
                                  style: textTheme.bodyMedium,
                                ),
                                if (order.installationDate != null)
                                  Text(
                                    'Installation Date: ${order.installationDate}',
                                    style: textTheme.bodySmall,
                                  ),
                                if (order.handoverReceivedBy != null)
                                  Text(
                                    'Handover: ${order.handoverReceivedBy}'
                                    '${order.handoverNotes != null ? ' — ${order.handoverNotes}' : ''}',
                                    style: textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          if (canManageOrders)
                            SizedBox(
                              width: 230,
                              child: DropdownButtonFormField<String>(
                                initialValue: _orderStatuses.contains(order.status)
                                    ? order.status
                                    : _orderStatuses.first,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Order Stage',
                                ),
                                items: [
                                  for (final s in _orderStatuses)
                                    DropdownMenuItem(value: s, child: Text(s)),
                                ],
                                onChanged: (next) {
                                  if (next != null && next != order.status) {
                                    _updateStatus(order, status: next);
                                  }
                                },
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: NikkooSpacing.sm),
                      LinearProgressIndicator(
                        value: order.totalMinor > 0
                            ? (order.paidMinor / order.totalMinor).clamp(0.0, 1.0)
                            : 0,
                        backgroundColor: NikkooColors.softCream,
                        color: NikkooColors.sageGreen,
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (int i = 0; i < _journeyStages.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: i <= _journeyStageIndex(order.status)
                                    ? NikkooColors.sageGreen.withValues(alpha: 0.45)
                                    : NikkooColors.softCream,
                                borderRadius: BorderRadius.circular(NikkooRadii.pill),
                                border: Border.all(color: NikkooColors.border),
                              ),
                              child: Text(
                                _journeyStages[i],
                                style: textTheme.labelSmall,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      Wrap(
                        spacing: NikkooSpacing.sm,
                        runSpacing: NikkooSpacing.sm,
                        children: [
                          if (canRecordPayments)
                            NikkooPrimaryButton(
                              label: 'Record Payment',
                              icon: Icons.payments_outlined,
                              onPressed: () => _openPaymentDialog(order),
                            ),
                          NikkooSecondaryButton(
                            label: _expandedPayments.contains(order.id)
                                ? 'Hide Payments'
                                : 'Payment History',
                            icon: Icons.receipt_long_outlined,
                            onPressed: () => _togglePayments(order.id),
                          ),
                          if (canManageOrders)
                            NikkooSecondaryButton(
                              label: 'Schedule Install',
                              icon: Icons.event_available_outlined,
                              onPressed: () => _openScheduleInstallDialog(order),
                            ),
                          if (canManageOrders || role == StaffRole.installer)
                            NikkooSecondaryButton(
                              label: 'Mark Installed',
                              icon: Icons.build_circle_outlined,
                              onPressed: () => _updateStatus(
                                order,
                                status: 'INSTALLATION_COMPLETED',
                              ),
                            ),
                          if (canManageOrders)
                            NikkooSecondaryButton(
                              label: 'Handover & Close',
                              icon: Icons.task_alt_rounded,
                              onPressed: () => _openHandoverDialog(order),
                            ),
                        ],
                      ),
                      if (_expandedPayments.contains(order.id)) ...[
                        const Divider(height: NikkooSpacing.lg),
                        Text('Recorded Payments', style: textTheme.titleSmall),
                        const SizedBox(height: NikkooSpacing.xs),
                        if ((_paymentsByOrder[order.id] ?? const <AdminPaymentRecord>[])
                            .isEmpty)
                          Text(
                            'No advance or balance payments recorded yet.',
                            style: textTheme.bodySmall,
                          )
                        else
                          for (final p in _paymentsByOrder[order.id]!)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '${QuotationMoney.formatMinor(p.amountMinor)} • ${p.method}'
                                '${p.reference != null ? ' • Ref: ${p.reference}' : ''}'
                                ' • ${p.paidAt.length >= 10 ? p.paidAt.substring(0, 10) : p.paidAt}',
                                style: textTheme.bodySmall,
                              ),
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

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({required this.order});
  final AdminOrder order;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  late final TextEditingController _amountCtrl;
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _method = 'UPI';

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: QuotationMoney.minorToDecimalInput(widget.order.remainingBalanceMinor),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Record Payment — ${widget.order.orderNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NikkooTextField(
              key: const Key('payment_amount_field'),
              controller: _amountCtrl,
              label: 'Amount (INR) *',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: NikkooSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _method,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Payment Method'),
              items: const [
                DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                DropdownMenuItem(
                  value: 'BANK_TRANSFER',
                  child: Text('Bank Transfer'),
                ),
                DropdownMenuItem(value: 'CARD', child: Text('Card')),
                DropdownMenuItem(value: 'CASH', child: Text('Cash')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _method = v);
              },
            ),
            const SizedBox(height: NikkooSpacing.sm),
            NikkooTextField(
              key: const Key('payment_reference_field'),
              controller: _refCtrl,
              label: 'Transaction Reference / UTR',
            ),
            const SizedBox(height: NikkooSpacing.sm),
            NikkooTextField(
              controller: _notesCtrl,
              label: 'Notes',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        NikkooPrimaryButton(
          label: 'Save Payment',
          onPressed: () {
            final amountMinor =
                QuotationMoney.parseDecimalToMinor(_amountCtrl.text);
            Navigator.of(context).pop((
              amountMinor: amountMinor,
              method: _method,
              reference: _refCtrl.text,
              notes: _notesCtrl.text,
            ));
          },
        ),
      ],
    );
  }
}

class _ScheduleInstallDialog extends StatefulWidget {
  const _ScheduleInstallDialog({required this.order, required this.team});
  final AdminOrder order;
  final List<AdminTeamMember> team;

  @override
  State<_ScheduleInstallDialog> createState() => _ScheduleInstallDialogState();
}

class _ScheduleInstallDialogState extends State<_ScheduleInstallDialog> {
  late final TextEditingController _dateCtrl;
  String? _installerId;

  @override
  void initState() {
    super.initState();
    _dateCtrl = TextEditingController(
      text: widget.order.installationDate ??
          DateTime.now()
              .add(const Duration(days: 7))
              .toIso8601String()
              .substring(0, 10),
    );
    _installerId = widget.order.installerId;
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Schedule Installation — ${widget.order.orderNumber}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NikkooTextField(
            key: const Key('install_date_field'),
            controller: _dateCtrl,
            label: 'Installation Date (YYYY-MM-DD) *',
          ),
          const SizedBox(height: NikkooSpacing.sm),
          if (widget.team.isNotEmpty)
            DropdownButtonFormField<String?>(
              initialValue: widget.team.any((t) => t.id == _installerId)
                  ? _installerId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Assign Installer'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Unassigned'),
                ),
                for (final m in widget.team)
                  DropdownMenuItem<String?>(
                    value: m.id,
                    child: Text('${m.fullName} (${m.role})'),
                  ),
              ],
              onChanged: (v) => setState(() => _installerId = v),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        NikkooPrimaryButton(
          label: 'Confirm Schedule',
          onPressed: () => Navigator.of(context).pop((
            date: _dateCtrl.text.trim(),
            installerId: _installerId,
          )),
        ),
      ],
    );
  }
}

class _HandoverDialog extends StatefulWidget {
  const _HandoverDialog({required this.order});
  final AdminOrder order;

  @override
  State<_HandoverDialog> createState() => _HandoverDialogState();
}

class _HandoverDialogState extends State<_HandoverDialog> {
  late final TextEditingController _receivedCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _receivedCtrl = TextEditingController(
      text: widget.order.handoverReceivedBy ?? '',
    );
    _notesCtrl = TextEditingController(text: widget.order.handoverNotes ?? '');
  }

  @override
  void dispose() {
    _receivedCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Handover & Close — ${widget.order.orderNumber}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NikkooTextField(
            key: const Key('handover_received_by_field'),
            controller: _receivedCtrl,
            label: 'Received By (Customer / Representative) *',
          ),
          const SizedBox(height: NikkooSpacing.sm),
          NikkooTextField(
            key: const Key('handover_notes_field'),
            controller: _notesCtrl,
            label: 'Handover Remarks',
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        NikkooPrimaryButton(
          label: 'Complete Handover & Close',
          onPressed: () {
            if (_receivedCtrl.text.trim().isNotEmpty) {
              Navigator.of(context).pop((
                receivedBy: _receivedCtrl.text.trim(),
                notes: _notesCtrl.text.trim(),
              ));
            }
          },
        ),
      ],
    );
  }
}
