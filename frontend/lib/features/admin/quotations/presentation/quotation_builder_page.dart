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
import '../../../field_team/models/field_visit_models.dart';
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';
import '../models/quotation_models.dart';
import '../services/quotation_repository.dart';

class _LineDraftControllers {
  _LineDraftControllers({
    this.measurementId,
    this.productVariantId,
    String? productName,
    String? fabricSelectionNote,
    String? roomName,
    String? windowLabel,
    String description = '',
    String quantity = '1',
    this.widthMm,
    this.heightMm,
    String unitPriceInr = '0.00',
  })  : productNameCtrl = TextEditingController(text: productName ?? ''),
        fabricCtrl = TextEditingController(text: fabricSelectionNote ?? ''),
        roomCtrl = TextEditingController(text: roomName ?? ''),
        windowCtrl = TextEditingController(text: windowLabel ?? ''),
        descriptionCtrl = TextEditingController(text: description),
        quantityCtrl = TextEditingController(text: quantity),
        unitPriceCtrl = TextEditingController(text: unitPriceInr);

  final String? measurementId;
  final String? productVariantId;
  final int? widthMm;
  final int? heightMm;
  final TextEditingController productNameCtrl;
  final TextEditingController fabricCtrl;
  final TextEditingController roomCtrl;
  final TextEditingController windowCtrl;
  final TextEditingController descriptionCtrl;
  final TextEditingController quantityCtrl;
  final TextEditingController unitPriceCtrl;

  void dispose() {
    productNameCtrl.dispose();
    fabricCtrl.dispose();
    roomCtrl.dispose();
    windowCtrl.dispose();
    descriptionCtrl.dispose();
    quantityCtrl.dispose();
    unitPriceCtrl.dispose();
  }

  QuotationLineInput toInput() {
    final qty = int.tryParse(quantityCtrl.text.trim()) ?? 1;
    final unitMinor = QuotationMoney.parseDecimalToMinor(unitPriceCtrl.text);
    return QuotationLineInput(
      measurementId: measurementId,
      productVariantId: productVariantId,
      productName: productNameCtrl.text.trim(),
      fabricSelectionNote: fabricCtrl.text.trim(),
      roomName: roomCtrl.text.trim(),
      windowLabel: windowCtrl.text.trim(),
      description: descriptionCtrl.text.trim().isEmpty
          ? 'Custom Window Treatment'
          : descriptionCtrl.text.trim(),
      quantity: qty < 1 ? 1 : qty,
      widthMm: widthMm,
      heightMm: heightMm,
      unitPriceMinor: unitMinor,
    );
  }
}

/// Interactive Quotation Builder supporting draft creation, draft editing, and site-visit import.
class QuotationBuilderPage extends ConsumerStatefulWidget {
  const QuotationBuilderPage({
    super.key,
    this.quotationId,
    this.initialCustomerId,
    this.initialSiteVisitId,
  });

  final String? quotationId;
  final String? initialCustomerId;
  final String? initialSiteVisitId;

  @override
  ConsumerState<QuotationBuilderPage> createState() =>
      _QuotationBuilderPageState();
}

class _QuotationBuilderPageState extends ConsumerState<QuotationBuilderPage> {
  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  bool _saving = false;
  bool _importingVisit = false;
  String? _error;

  List<AdminCustomer> _customers = const <AdminCustomer>[];
  List<SiteVisitRecord> _visits = const <SiteVisitRecord>[];
  String? _selectedCustomerId;
  String? _selectedVisitId;

  final List<_LineDraftControllers> _lines = <_LineDraftControllers>[];
  final _installationCtrl = TextEditingController(text: '0.00');
  final _additionalCtrl = TextEditingController(text: '0.00');
  final _discountCtrl = TextEditingController(text: '0.00');
  final _gstCtrl = TextEditingController(text: '18');
  final _validUntilCtrl = TextEditingController();
  final _termsCtrl = TextEditingController(
    text:
        '1. 50% advance on order confirmation, balance before installation.\n2. Tailoring & procurement timeline: 10–14 working days after confirmation.',
  );
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final ctrl in [
      _installationCtrl,
      _additionalCtrl,
      _discountCtrl,
      _gstCtrl,
    ]) {
      ctrl.addListener(_refreshTotals);
    }
    _loadInitial();
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    _installationCtrl.dispose();
    _additionalCtrl.dispose();
    _discountCtrl.dispose();
    _gstCtrl.dispose();
    _validUntilCtrl.dispose();
    _termsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _refreshTotals() {
    if (mounted) setState(() {});
  }

  void _addLine([_LineDraftControllers? custom]) {
    final row = custom ?? _LineDraftControllers();
    row.quantityCtrl.addListener(_refreshTotals);
    row.unitPriceCtrl.addListener(_refreshTotals);
    _lines.add(row);
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final adminRepo = ref.read(adminRepositoryProvider);
      final quoteRepo = ref.read(quotationRepositoryProvider);

      final customersPage = await adminRepo.listCustomers(limit: 100);
      List<SiteVisitRecord> visits = const <SiteVisitRecord>[];
      try {
        visits = await quoteRepo.listSiteVisits();
      } catch (_) {
        // Site visits dropdown is optional
      }

      if (widget.quotationId != null) {
        final existing = await quoteRepo.getQuotation(widget.quotationId!);
        if (!existing.isDraft) {
          throw StateError(
            'Issued quotations (${existing.status}) cannot be edited directly. Create a revision instead.',
          );
        }
        _selectedCustomerId = existing.customerId;
        _selectedVisitId = existing.siteVisitId;
        _installationCtrl.text =
            QuotationMoney.minorToDecimalInput(existing.installationChargeMinor);
        _additionalCtrl.text =
            QuotationMoney.minorToDecimalInput(existing.additionalChargeMinor);
        _discountCtrl.text =
            QuotationMoney.minorToDecimalInput(existing.discountMinor);
        _gstCtrl.text = existing.gstRatePercent.toStringAsFixed(0);
        _validUntilCtrl.text = existing.validUntil ?? '';
        _termsCtrl.text = existing.termsAndConditions ?? '';
        _notesCtrl.text = existing.notes ?? '';
        for (final item in existing.items) {
          _addLine(
            _LineDraftControllers(
              measurementId: item.measurementId,
              productVariantId: item.productVariantId,
              productName: item.productName,
              fabricSelectionNote: item.fabricSelectionNote,
              roomName: item.roomName,
              windowLabel: item.windowLabel,
              description: item.description,
              quantity: '${item.quantity}',
              widthMm: item.widthMm,
              heightMm: item.heightMm,
              unitPriceInr: QuotationMoney.minorToDecimalInput(item.unitPriceMinor),
            ),
          );
        }
      } else {
        _selectedCustomerId = widget.initialCustomerId ??
            (customersPage.items.isNotEmpty ? customersPage.items.first.id : null);
        _selectedVisitId = widget.initialSiteVisitId;
        _validUntilCtrl.text = DateTime.now()
            .add(const Duration(days: 15))
            .toIso8601String()
            .substring(0, 10);
        _addLine();
      }

      if (!mounted) return;
      setState(() {
        _customers = customersPage.items;
        _visits = visits;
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

  Future<void> _importFromSiteVisit() async {
    final visitId = _selectedVisitId;
    if (visitId == null || visitId.isEmpty) return;
    setState(() => _importingVisit = true);
    try {
      final quoteRepo = ref.read(quotationRepositoryProvider);
      final measurements = await quoteRepo.listVisitMeasurements(visitId);
      final fabrics = await quoteRepo.listVisitFabrics(visitId);

      if (measurements.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No measurements recorded on this site visit yet.'),
          ),
        );
        setState(() => _importingVisit = false);
        return;
      }

      final fabricByMeasurement = <String, FabricSelectionRecord>{
        for (final f in fabrics)
          if (f.measurementId != null) f.measurementId!: f,
      };
      final fabricByRoom = <String, FabricSelectionRecord>{
        for (final f in fabrics) f.roomName.toLowerCase(): f,
      };

      setState(() {
        for (final l in _lines) {
          l.dispose();
        }
        _lines.clear();
        for (final m in measurements) {
          final fabric = fabricByMeasurement[m.id] ??
              fabricByRoom[m.roomName.toLowerCase()];
          final fabricSummary = fabric == null
              ? null
              : [
                  fabric.fabricName,
                  fabric.colourPreference,
                  fabric.liningType != 'NONE' ? '${fabric.liningType} lining' : null,
                  fabric.pleatStyle,
                  fabric.trackOrRodType,
                ].where((e) => e != null && e.trim().isNotEmpty).join(' • ');

          _addLine(
            _LineDraftControllers(
              measurementId: m.id,
              roomName: m.roomName,
              windowLabel: m.windowLabel,
              productName: m.productRequirement,
              fabricSelectionNote: fabricSummary,
              description:
                  '${m.productRequirement} — ${m.roomName} (${m.windowLabel}, ${m.widthMm}x${m.heightMm} mm)',
              quantity: '1',
              widthMm: m.widthMm,
              heightMm: m.heightMm,
              unitPriceInr: '0.00',
            ),
          );
        }
        _importingVisit = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _importingVisit = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $err')),
      );
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCustomerId == null || _selectedCustomerId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer.')),
      );
      return;
    }
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one quotation line item.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(quotationRepositoryProvider);
      final items = _lines.map((e) => e.toInput()).toList();
      final installMinor = QuotationMoney.parseDecimalToMinor(_installationCtrl.text);
      final additionalMinor = QuotationMoney.parseDecimalToMinor(_additionalCtrl.text);
      final discountMinor = QuotationMoney.parseDecimalToMinor(_discountCtrl.text);
      final gst = double.tryParse(_gstCtrl.text.trim()) ?? 18;
      final validUntil = _validUntilCtrl.text.trim();

      final saved = widget.quotationId == null
          ? await repo.createQuotation(
              customerId: _selectedCustomerId!,
              siteVisitId: _selectedVisitId,
              installationChargeMinor: installMinor,
              additionalChargeMinor: additionalMinor,
              discountMinor: discountMinor,
              gstRatePercent: gst,
              validUntil: validUntil.isEmpty ? null : validUntil,
              termsAndConditions: _termsCtrl.text,
              notes: _notesCtrl.text,
              items: items,
            )
          : await repo.updateDraftQuotation(
              widget.quotationId!,
              siteVisitId: _selectedVisitId,
              installationChargeMinor: installMinor,
              additionalChargeMinor: additionalMinor,
              discountMinor: discountMinor,
              gstRatePercent: gst,
              validUntil: validUntil.isEmpty ? null : validUntil,
              termsAndConditions: _termsCtrl.text,
              notes: _notesCtrl.text,
              items: items,
            );

      if (!mounted) return;
      context.go(AppRoutes.adminQuotationDetailPath(saved.id));
    } catch (err) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save quotation: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final preview = QuotationMoney.calculatePreview(
      items: _lines.map((e) => e.toInput()).toList(),
      installationChargeMinor:
          QuotationMoney.parseDecimalToMinor(_installationCtrl.text),
      additionalChargeMinor:
          QuotationMoney.parseDecimalToMinor(_additionalCtrl.text),
      discountMinor: QuotationMoney.parseDecimalToMinor(_discountCtrl.text),
      gstRatePercent: double.tryParse(_gstCtrl.text.trim()) ?? 18,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: widget.quotationId == null ? 'New Proposal' : 'Edit Draft',
          eyebrowColor: NikkooColors.softSkyBlue,
          title: widget.quotationId == null
              ? 'Quotation Builder'
              : 'Edit Draft Quotation',
          subtitle:
              'Exact decimal pricing with separated taxable value, GST calculation, and site visit measurement import.',
          trailing: NikkooSecondaryButton(
            label: 'Back to Quotations',
            icon: Icons.arrow_back_rounded,
            onPressed: () => context.go(AppRoutes.adminQuotations),
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading builder...')
        else if (_error != null)
          NikkooErrorState(
            message: _error!,
            onRetry: _loadInitial,
          )
        else
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. Customer & Site Visit Link', style: textTheme.titleLarge),
                        const SizedBox(height: NikkooSpacing.md),
                        DropdownButtonFormField<String>(
                          key: const Key('quote_customer_dropdown'),
                          initialValue: _customers.any((c) => c.id == _selectedCustomerId)
                              ? _selectedCustomerId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Select Customer *',
                          ),
                          items: [
                            for (final c in _customers)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.fullName} (${c.phone})'),
                              ),
                          ],
                          onChanged: widget.quotationId == null
                              ? (val) => setState(() => _selectedCustomerId = val)
                              : null,
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Customer required' : null,
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                initialValue: _visits.any((v) => v.id == _selectedVisitId)
                                    ? _selectedVisitId
                                    : null,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Linked Site Visit (Optional)',
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('None (manual line items)'),
                                  ),
                                  for (final v in _visits)
                                    DropdownMenuItem<String?>(
                                      value: v.id,
                                      child: Text(
                                        'Visit ${v.id.substring(0, v.id.length < 8 ? v.id.length : 8)} • ${v.measurementCount} rooms • ${v.status}',
                                      ),
                                    ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _selectedVisitId = val),
                              ),
                            ),
                            const SizedBox(width: NikkooSpacing.sm),
                            NikkooSecondaryButton(
                              label: _importingVisit
                                  ? 'Importing...'
                                  : 'Import Measurements',
                              icon: Icons.straighten_rounded,
                              onPressed: (_selectedVisitId == null || _importingVisit)
                                  ? null
                                  : _importFromSiteVisit,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('2. Line Items', style: textTheme.titleLarge),
                            ),
                            NikkooSecondaryButton(
                              label: 'Add Item',
                              icon: Icons.add_rounded,
                              onPressed: () => setState(() => _addLine()),
                            ),
                          ],
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        for (int idx = 0; idx < _lines.length; idx++) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: NikkooSpacing.md),
                            padding: const EdgeInsets.all(NikkooSpacing.md),
                            decoration: BoxDecoration(
                              color: NikkooColors.softCream,
                              borderRadius: BorderRadius.circular(NikkooRadii.md),
                              border: Border.all(color: NikkooColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Line Item #${idx + 1}',
                                        style: textTheme.titleMedium,
                                      ),
                                    ),
                                    if (_lines.length > 1)
                                      IconButton(
                                        tooltip: 'Remove item',
                                        onPressed: () {
                                          setState(() {
                                            final removed = _lines.removeAt(idx);
                                            removed.dispose();
                                          });
                                        },
                                        icon: const Icon(Icons.delete_outline_rounded),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: NikkooSpacing.sm),
                                NikkooTextField(
                                  key: Key('quote_item_desc_$idx'),
                                  controller: _lines[idx].descriptionCtrl,
                                  label: 'Item Description *',
                                  hintText: 'e.g. Belgian Linen Sheer Curtain + Track',
                                  validator: (v) =>
                                      v == null || v.trim().length < 2
                                          ? 'Description required'
                                          : null,
                                ),
                                const SizedBox(height: NikkooSpacing.sm),
                                Wrap(
                                  spacing: NikkooSpacing.sm,
                                  runSpacing: NikkooSpacing.sm,
                                  children: [
                                    SizedBox(
                                      width: 180,
                                      child: NikkooTextField(
                                        controller: _lines[idx].roomCtrl,
                                        label: 'Room',
                                        hintText: 'Living Room',
                                      ),
                                    ),
                                    SizedBox(
                                      width: 180,
                                      child: NikkooTextField(
                                        controller: _lines[idx].windowCtrl,
                                        label: 'Window',
                                        hintText: 'Balcony Slider',
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: NikkooTextField(
                                        controller: _lines[idx].productNameCtrl,
                                        label: 'Product / Category',
                                        hintText: 'Curtains / Roman Blinds',
                                      ),
                                    ),
                                    SizedBox(
                                      width: 240,
                                      child: NikkooTextField(
                                        controller: _lines[idx].fabricCtrl,
                                        label: 'Fabric & Finish Note',
                                        hintText: 'Ivory Sheer • Blackout Lining',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: NikkooSpacing.sm),
                                Wrap(
                                  spacing: NikkooSpacing.sm,
                                  runSpacing: NikkooSpacing.sm,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 110,
                                      child: NikkooTextField(
                                        key: Key('quote_item_qty_$idx'),
                                        controller: _lines[idx].quantityCtrl,
                                        label: 'Qty *',
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 170,
                                      child: NikkooTextField(
                                        key: Key('quote_item_rate_$idx'),
                                        controller: _lines[idx].unitPriceCtrl,
                                        label: 'Unit Rate (INR) *',
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Line Total: ${QuotationMoney.formatMinor(_lines[idx].toInput().quantity * _lines[idx].toInput().unitPriceMinor)}',
                                      style: textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '3. Charges, Discount, GST & Validity',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        Wrap(
                          spacing: NikkooSpacing.md,
                          runSpacing: NikkooSpacing.md,
                          children: [
                            SizedBox(
                              width: 190,
                              child: NikkooTextField(
                                key: const Key('quote_install_charge'),
                                controller: _installationCtrl,
                                label: 'Installation Charge (INR)',
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 190,
                              child: NikkooTextField(
                                key: const Key('quote_additional_charge'),
                                controller: _additionalCtrl,
                                label: 'Additional Charge (INR)',
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 190,
                              child: NikkooTextField(
                                key: const Key('quote_discount'),
                                controller: _discountCtrl,
                                label: 'Discount (INR)',
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 130,
                              child: NikkooTextField(
                                key: const Key('quote_gst_rate'),
                                controller: _gstCtrl,
                                label: 'GST %',
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 190,
                              child: NikkooTextField(
                                key: const Key('quote_valid_until'),
                                controller: _validUntilCtrl,
                                label: 'Valid Until (YYYY-MM-DD)',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        NikkooTextField(
                          controller: _termsCtrl,
                          label: 'Terms & Conditions',
                          maxLines: 3,
                        ),
                        const SizedBox(height: NikkooSpacing.md),
                        NikkooTextField(
                          controller: _notesCtrl,
                          label: 'Notes for Customer',
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                Card(
                  color: NikkooColors.softCream,
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Financial Breakdown', style: textTheme.titleLarge),
                        const SizedBox(height: NikkooSpacing.sm),
                        _SummaryRow(
                          label: 'Items Subtotal',
                          value: QuotationMoney.formatMinor(preview.subtotalMinor),
                        ),
                        _SummaryRow(
                          label: 'Installation Charges',
                          value: QuotationMoney.formatMinor(
                            preview.installationChargeMinor,
                          ),
                        ),
                        _SummaryRow(
                          label: 'Additional Charges',
                          value: QuotationMoney.formatMinor(
                            preview.additionalChargeMinor,
                          ),
                        ),
                        _SummaryRow(
                          label: 'Discount',
                          value:
                              '- ${QuotationMoney.formatMinor(preview.discountMinor)}',
                        ),
                        const Divider(height: NikkooSpacing.lg),
                        _SummaryRow(
                          label: 'Taxable Value',
                          value: QuotationMoney.formatMinor(
                            preview.taxableValueMinor,
                          ),
                          bold: true,
                        ),
                        _SummaryRow(
                          label:
                              'GST (${preview.gstRatePercent.toStringAsFixed(0)}%)',
                          value: QuotationMoney.formatMinor(preview.taxMinor),
                        ),
                        const Divider(height: NikkooSpacing.lg),
                        _SummaryRow(
                          label: 'Grand Total',
                          value: QuotationMoney.formatMinor(preview.totalMinor),
                          bold: true,
                          large: true,
                        ),
                        const SizedBox(height: NikkooSpacing.lg),
                        Wrap(
                          spacing: NikkooSpacing.sm,
                          children: [
                            NikkooPrimaryButton(
                              label: _saving
                                  ? 'Saving...'
                                  : (widget.quotationId == null
                                      ? 'Create Draft Quotation'
                                      : 'Save Draft Changes'),
                              icon: Icons.check_rounded,
                              onPressed: _saving ? null : _save,
                            ),
                            NikkooSecondaryButton(
                              label: 'Cancel',
                              onPressed: () => context.go(AppRoutes.adminQuotations),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.large = false,
  });

  final String label;
  final String value;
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
          Text(value, style: style),
        ],
      ),
    );
  }
}
