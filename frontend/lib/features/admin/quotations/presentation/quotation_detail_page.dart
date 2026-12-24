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
import '../models/quotation_models.dart';
import '../services/quotation_repository.dart';

/// Detailed Quotation view with PDF export, WhatsApp/Email sharing, revisions, and Order conversion.
class QuotationDetailPage extends ConsumerStatefulWidget {
  const QuotationDetailPage({
    super.key,
    required this.quotationId,
  });

  final String quotationId;

  @override
  ConsumerState<QuotationDetailPage> createState() =>
      _QuotationDetailPageState();
}

class _QuotationDetailPageState extends ConsumerState<QuotationDetailPage> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  QuotationModel? _quotation;
  List<QuotationModel> _revisions = const <QuotationModel>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant QuotationDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quotationId != widget.quotationId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(quotationRepositoryProvider);
      final quote = await repo.getQuotation(widget.quotationId);
      final revisions = await repo.listRevisions(widget.quotationId);
      if (!mounted) return;
      setState(() {
        _quotation = quote;
        _revisions = revisions;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _downloadPdf() async {
    final q = _quotation;
    if (q == null) return;
    setState(() => _busy = true);
    try {
      final bytes =
          await ref.read(quotationRepositoryProvider).downloadPdfBytes(q.id);
      await ref.read(externalLinkServiceProvider).openDataPdf(bytes);
      if (!mounted) return;
      setState(() => _busy = false);
      final kb = (bytes.length / 1024).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'PDF generated: ${q.quoteNumber}-v${q.version}.pdf ($kb KB)',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF download failed: $err')),
      );
    }
  }

  Future<void> _share(String channel) async {
    final q = _quotation;
    if (q == null) return;
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(quotationRepositoryProvider)
          .shareQuotation(q.id, channel: channel);
      final link = channel == 'WHATSAPP' ? res.whatsappUrl : res.mailtoUrl;
      await ref.read(externalLinkServiceProvider).openExternalUrl(link);
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Shared v${res.quotation.version} via ${res.channel} to ${res.recipient}',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Share failed: $err')),
      );
    }
  }

  Future<void> _updateStatus(String status) async {
    final q = _quotation;
    if (q == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quotationRepositoryProvider)
          .updateStatus(q.id, status: status);
      await _load();
      if (!mounted) return;
      setState(() => _busy = false);
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status update failed: $err')),
      );
    }
  }

  Future<void> _createRevision() async {
    final q = _quotation;
    if (q == null) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => _RevisionReasonDialog(
        quoteNumber: q.quoteNumber,
        version: q.version,
      ),
    );
    if (reason == null) return;

    setState(() => _busy = true);
    try {
      final revised = await ref
          .read(quotationRepositoryProvider)
          .reviseQuotation(q.id, revisionReason: reason);
      if (!mounted) return;
      setState(() => _busy = false);
      context.go(AppRoutes.adminQuotationDetailPath(revised.id));
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create revision: $err')),
      );
    }
  }

  Future<void> _convertToOrder() async {
    final q = _quotation;
    if (q == null) return;
    setState(() => _busy = true);
    try {
      final order =
          await ref.read(quotationRepositoryProvider).convertToOrder(q.id);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order ${order.orderNumber} created.')),
      );
      context.go(AppRoutes.adminOrders);
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order conversion failed: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final q = _quotation;

    if (_loading) {
      return const NikkooLoadingState(message: 'Loading quotation...');
    }
    if (_error != null || q == null) {
      return NikkooErrorState(
        message: _error ?? 'Quotation not found',
        onRetry: _load,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Quotation v${q.version} • ${q.status}',
          eyebrowColor: q.isApproved ? NikkooColors.sageGreen : NikkooColors.lavender,
          title: q.quoteNumber,
          subtitle: q.revisionReason != null
              ? 'Revision note: ${q.revisionReason}'
              : (q.validUntil != null ? 'Valid until ${q.validUntil}' : null),
          trailing: NikkooSecondaryButton(
            label: 'All Quotations',
            icon: Icons.arrow_back_rounded,
            onPressed: () => context.go(AppRoutes.adminQuotations),
          ),
        ),
        const SizedBox(height: NikkooSpacing.md),
        if (q.isIssued)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: NikkooSpacing.md),
            padding: const EdgeInsets.all(NikkooSpacing.md),
            decoration: BoxDecoration(
              color: NikkooColors.butterYellow,
              borderRadius: BorderRadius.circular(NikkooRadii.md),
              border: Border.all(color: NikkooColors.border),
            ),
            child: Text(
              'Version ${q.version} is locked (${q.status}) to preserve issued history. Use "Create Revision" to issue an updated quotation.',
              style: textTheme.bodyMedium,
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(NikkooSpacing.md),
            child: Wrap(
              spacing: NikkooSpacing.sm,
              runSpacing: NikkooSpacing.sm,
              children: [
                if (q.isDraft)
                  NikkooSecondaryButton(
                    label: 'Edit Draft',
                    icon: Icons.edit_outlined,
                    onPressed: _busy
                        ? null
                        : () => context.go(AppRoutes.adminQuotationEditPath(q.id)),
                  ),
                NikkooSecondaryButton(
                  label: 'Download PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  onPressed: _busy ? null : _downloadPdf,
                ),
                NikkooSecondaryButton(
                  label: 'Share WhatsApp',
                  icon: Icons.chat_bubble_outline_rounded,
                  onPressed: _busy ? null : () => _share('WHATSAPP'),
                ),
                NikkooSecondaryButton(
                  label: 'Share Email',
                  icon: Icons.email_outlined,
                  onPressed: _busy ? null : () => _share('EMAIL'),
                ),
                NikkooSecondaryButton(
                  label: 'Create Revision',
                  icon: Icons.history_rounded,
                  onPressed: _busy ? null : _createRevision,
                ),
                if (q.status != 'APPROVED' && q.status != 'REJECTED')
                  NikkooPrimaryButton(
                    label: 'Mark Approved',
                    icon: Icons.verified_outlined,
                    onPressed: _busy ? null : () => _updateStatus('APPROVED'),
                  ),
                if (q.status != 'APPROVED' && q.status != 'REJECTED')
                  NikkooSecondaryButton(
                    label: 'Mark Rejected',
                    icon: Icons.close_rounded,
                    onPressed: _busy ? null : () => _updateStatus('REJECTED'),
                  ),
                if (q.isApproved)
                  NikkooPrimaryButton(
                    label: 'Convert to Order',
                    icon: Icons.shopping_bag_outlined,
                    onPressed: _busy ? null : _convertToOrder,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_revisions.length > 1) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Version History', style: textTheme.titleMedium),
                  const SizedBox(height: NikkooSpacing.sm),
                  Wrap(
                    spacing: NikkooSpacing.xs,
                    runSpacing: NikkooSpacing.xs,
                    children: [
                      for (final rev in _revisions)
                        ActionChip(
                          label: Text(
                            'v${rev.version} (${rev.status}) • ${QuotationMoney.formatMinor(rev.totalMinor)}',
                          ),
                          backgroundColor: rev.id == q.id
                              ? NikkooColors.pastelPink
                              : NikkooColors.softCream,
                          onPressed: () {
                            if (rev.id != q.id) {
                              context.go(AppRoutes.adminQuotationDetailPath(rev.id));
                            }
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: NikkooSpacing.lg),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(NikkooSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Line Items', style: textTheme.titleLarge),
                const SizedBox(height: NikkooSpacing.md),
                for (int idx = 0; idx < q.items.length; idx++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: NikkooSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${idx + 1}. ${q.items[idx].description}',
                                style: textTheme.titleMedium,
                              ),
                              if (q.items[idx].roomName != null ||
                                  q.items[idx].windowLabel != null ||
                                  q.items[idx].fabricSelectionNote != null)
                                Text(
                                  [
                                    q.items[idx].roomName,
                                    q.items[idx].windowLabel,
                                    q.items[idx].productName,
                                    q.items[idx].fabricSelectionNote,
                                  ]
                                      .where((e) => e != null && e.isNotEmpty)
                                      .join(' • '),
                                  style: textTheme.bodySmall,
                                ),
                              Text(
                                'Qty ${q.items[idx].quantity} × ${QuotationMoney.formatMinor(q.items[idx].unitPriceMinor)}',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          QuotationMoney.formatMinor(q.items[idx].lineTotalMinor),
                          style: textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  if (idx < q.items.length - 1) const Divider(),
                ],
                const Divider(height: NikkooSpacing.xl),
                _DetailTotalRow('Items Subtotal', q.subtotalMinor),
                _DetailTotalRow('Installation Charges', q.installationChargeMinor),
                _DetailTotalRow('Additional Charges', q.additionalChargeMinor),
                _DetailTotalRow('Discount', -q.discountMinor),
                const Divider(height: NikkooSpacing.md),
                _DetailTotalRow('Taxable Value', q.taxableValueMinor, bold: true),
                _DetailTotalRow(
                  'GST (${q.gstRatePercent.toStringAsFixed(0)}%)',
                  q.taxMinor,
                ),
                const Divider(height: NikkooSpacing.md),
                _DetailTotalRow('Grand Total', q.totalMinor, bold: true, large: true),
                if (q.termsAndConditions != null &&
                    q.termsAndConditions!.isNotEmpty) ...[
                  const SizedBox(height: NikkooSpacing.lg),
                  Text('Terms & Conditions', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(q.termsAndConditions!, style: textTheme.bodyMedium),
                ],
                if (q.notes != null && q.notes!.isNotEmpty) ...[
                  const SizedBox(height: NikkooSpacing.md),
                  Text('Notes', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(q.notes!, style: textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RevisionReasonDialog extends StatefulWidget {
  const _RevisionReasonDialog({
    required this.quoteNumber,
    required this.version,
  });

  final String quoteNumber;
  final int version;

  @override
  State<_RevisionReasonDialog> createState() => _RevisionReasonDialogState();
}

class _RevisionReasonDialogState extends State<_RevisionReasonDialog> {
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Revise ${widget.quoteNumber} (v${widget.version})'),
      content: NikkooTextField(
        key: const Key('revision_reason_field'),
        controller: _reasonCtrl,
        label: 'Revision Reason *',
        hintText: 'e.g. Updated fabric to blackout linen & adjusted discount',
        maxLines: 2,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        NikkooPrimaryButton(
          label: 'Create Revision',
          onPressed: () {
            if (_reasonCtrl.text.trim().length >= 2) {
              Navigator.of(context).pop(_reasonCtrl.text.trim());
            }
          },
        ),
      ],
    );
  }
}

class _DetailTotalRow extends StatelessWidget {
  const _DetailTotalRow(
    this.label,
    this.minor, {
    this.bold = false,
    this.large = false,
  });

  final String label;
  final int minor;
  final bool bold;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = large
        ? textTheme.titleLarge
        : (bold ? textTheme.titleMedium : textTheme.bodyMedium);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(QuotationMoney.formatMinor(minor), style: style),
        ],
      ),
    );
  }
}
