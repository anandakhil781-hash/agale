import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_form_fields.dart';
import '../../../core/widgets/nikkoo_loading_state.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/services/external_link_service.dart';
import '../../admin/models/admin_models.dart';
import '../../booking/models/booking_models.dart';
import '../models/field_visit_models.dart';
import '../services/field_visit_repository.dart';

/// Complete Field Team Site Visit workspace: appointment details, arrival, measurements, fabrics, photos, and completion.
class SiteVisitWorkspacePage extends ConsumerStatefulWidget {
  const SiteVisitWorkspacePage({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  ConsumerState<SiteVisitWorkspacePage> createState() =>
      _SiteVisitWorkspacePageState();
}

class _SiteVisitWorkspacePageState extends ConsumerState<SiteVisitWorkspacePage> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  AdminAppointment? _appointment;
  SiteVisitRecord? _visit;
  List<RoomMeasurementRecord> _measurements = const <RoomMeasurementRecord>[];
  List<FabricSelectionRecord> _fabrics = const <FabricSelectionRecord>[];

  final _preferencesCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _preferencesCtrl.dispose();
    _budgetCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(fieldVisitRepositoryProvider);
      final appt = await repo.getAppointment(widget.appointmentId);
      final visit = await repo.findVisitByAppointment(widget.appointmentId);

      var measurements = const <RoomMeasurementRecord>[];
      var fabrics = const <FabricSelectionRecord>[];
      if (visit != null) {
        measurements = await repo.listMeasurements(visit.id);
        fabrics = await repo.listFabricSelections(visit.id);
        _preferencesCtrl.text = visit.customerPreferences ?? '';
        _budgetCtrl.text = visit.budgetExpectation ?? '';
        _remarksCtrl.text = visit.summaryNotes ?? '';
      }

      if (!mounted) return;
      setState(() {
        _appointment = appt;
        _visit = visit;
        _measurements = measurements;
        _fabrics = fabrics;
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

  Future<void> _markArrival() async {
    setState(() => _busy = true);
    try {
      final visit = await ref
          .read(fieldVisitRepositoryProvider)
          .startVisit(widget.appointmentId);
      if (!mounted) return;
      setState(() {
        _visit = visit;
        _busy = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _saveNotes() async {
    if (_visit == null) return;
    setState(() => _busy = true);
    try {
      final updated = await ref.read(fieldVisitRepositoryProvider).updateVisit(
            _visit!.id,
            customerPreferences: _preferencesCtrl.text.trim(),
            budgetExpectation: _budgetCtrl.text.trim(),
            summaryNotes: _remarksCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _visit = updated;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Site visit preferences & remarks saved.')),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $err')),
      );
    }
  }

  Future<void> _uploadSitePhotos() async {
    if (_visit == null) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;

    final drafts = <RoomPhotoDraft>[];
    for (final f in picked.files) {
      final bytes = f.bytes;
      if (bytes == null || bytes.isEmpty) continue;
      final ext = (f.extension ?? '').toLowerCase();
      final mime = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      drafts.add(RoomPhotoDraft(name: f.name, mimeType: mime, bytes: bytes));
    }
    if (drafts.isEmpty) return;

    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(fieldVisitRepositoryProvider)
          .uploadSitePhotos(_visit!.id, drafts);
      if (!mounted) return;
      setState(() {
        _visit = updated;
        _busy = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $err')),
      );
    }
  }

  Future<void> _completeVisit() async {
    if (_visit == null) return;
    setState(() => _busy = true);
    try {
      final updated = await ref.read(fieldVisitRepositoryProvider).submitVisit(
            _visit!.id,
            customerPreferences: _preferencesCtrl.text.trim(),
            budgetExpectation: _budgetCtrl.text.trim(),
            summaryNotes: _remarksCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _visit = updated;
        _busy = false;
      });
      await _loadAll();
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _openAddMeasurementDialog() async {
    if (_visit == null) return;
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _AddMeasurementDialog(siteVisitId: _visit!.id),
    );
    if (created == true) await _loadAll();
  }

  Future<void> _openAddFabricDialog() async {
    if (_visit == null) return;
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _AddFabricDialog(
        siteVisitId: _visit!.id,
        measurements: _measurements,
      ),
    );
    if (created == true) await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const NikkooLoadingState(message: 'Loading site visit details...');
    }
    if (_error != null && _appointment == null) {
      return NikkooErrorState(message: _error!, onRetry: _loadAll);
    }

    final appt = _appointment!;
    final links = ref.read(externalLinkServiceProvider);

    // Group measurements by room name for multi-room / multi-window display
    final groupedMeasurements = <String, List<RoomMeasurementRecord>>{};
    for (final m in _measurements) {
      groupedMeasurements
          .putIfAbsent(m.roomName, () => <RoomMeasurementRecord>[])
          .add(m);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: NikkooSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => context.go(AppRoutes.admin),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back to Dashboard'),
            ),
            Text(appt.bookingReference, style: textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: NikkooSpacing.sm),
        NikkooSectionHeading(
          eyebrow: 'Site Visit Workspace',
          eyebrowColor: NikkooColors.pastelPink,
          title: appt.customerName ?? 'Customer Visit',
          subtitle: '${appt.scheduledDate} • ${appt.timeSlot} • Status: ${appt.status}',
          trailing: _visit == null
              ? NikkooPrimaryButton(
                  label: 'Mark Arrival',
                  icon: Icons.location_on_rounded,
                  isLoading: _busy,
                  onPressed: _markArrival,
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NikkooSpacing.md,
                    vertical: NikkooSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: _visit!.isSubmitted
                        ? NikkooColors.sageGreen
                        : NikkooColors.butterYellow,
                    borderRadius: BorderRadius.circular(NikkooRadii.pill),
                  ),
                  child: Text(
                    _visit!.isSubmitted ? 'VISIT COMPLETED' : 'ARRIVED • IN PROGRESS',
                    style: textTheme.labelMedium,
                  ),
                ),
        ),
        const SizedBox(height: NikkooSpacing.lg),

        // 1. Appointment Details Card
        Card(
          color: NikkooColors.softCream,
          child: Padding(
            padding: const EdgeInsets.all(NikkooSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appointment & Customer Details', style: textTheme.titleLarge),
                const SizedBox(height: NikkooSpacing.md),
                NikkooResponsiveGrid(
                  maxColumns: 2,
                  spacing: NikkooSpacing.md,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Customer: ${appt.customerName ?? 'Customer'}',
                            style: textTheme.titleMedium),
                        if (appt.customerPhone != null)
                          Text('Phone: ${appt.customerPhone}'),
                        if (appt.customerWhatsapp != null)
                          Text('WhatsApp: ${appt.customerWhatsapp}'),
                        Text('Complete Address: ${appt.address}, ${appt.propertyLocation}'),
                        Text(
                          'Property: ${appt.propertyType} • ${appt.homeStage} • ${appt.roomCount} rooms',
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Requirements: ${appt.productInterests.join(', ')}'),
                        if (appt.customerNotes != null && appt.customerNotes!.isNotEmpty)
                          Text('Special Instructions: ${appt.customerNotes}'),
                        Text('Customer Photos Uploaded: ${appt.customerPhotoKeys.length}'),
                        const SizedBox(height: NikkooSpacing.sm),
                        Wrap(
                          spacing: NikkooSpacing.xs,
                          runSpacing: NikkooSpacing.xs,
                          children: [
                            if (appt.customerPhone != null)
                              NikkooSecondaryButton(
                                label: 'Call',
                                icon: Icons.call_outlined,
                                pastelBackground: NikkooColors.warmWhite,
                                onPressed: () =>
                                    links.openPhoneCall(appt.customerPhone!),
                              ),
                            if (appt.customerWhatsapp != null)
                              NikkooSecondaryButton(
                                label: 'WhatsApp',
                                icon: Icons.chat_outlined,
                                pastelBackground: NikkooColors.warmWhite,
                                onPressed: () => links.openWhatsAppEnquiry(
                                  message:
                                      'Hello ${appt.customerName ?? ''}, Nikkoo specialist arriving for ${appt.bookingReference}.',
                                ),
                              ),
                            if (appt.mapDirectionsUrl != null)
                              NikkooSecondaryButton(
                                label: 'Map Directions',
                                icon: Icons.directions_outlined,
                                pastelBackground: NikkooColors.warmWhite,
                                onPressed: () =>
                                    links.openExternalUrl(appt.mapDirectionsUrl!),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (_visit == null) ...[
          const SizedBox(height: NikkooSpacing.lg),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(NikkooSpacing.xl),
              child: Text(
                'Click "Mark Arrival" above when you reach the site to record room measurements, fabric selections, and photos.',
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: NikkooSpacing.xl),

          // 2. Room & Window Measurements
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Room & Window Measurements (${_measurements.length})',
                  style: textTheme.headlineSmall,
                ),
              ),
              if (!_visit!.isSubmitted) ...[
                const SizedBox(width: NikkooSpacing.sm),
                NikkooPrimaryButton(
                  label: 'Add Measurement',
                  icon: Icons.straighten_rounded,
                  onPressed: _openAddMeasurementDialog,
                ),
              ],
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          if (groupedMeasurements.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(NikkooSpacing.lg),
                child: Text('No measurements recorded yet. Add each room and window.'),
              ),
            )
          else
            for (final entry in groupedMeasurements.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: NikkooSpacing.md),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.key, style: textTheme.titleLarge),
                        const Divider(),
                        for (final m in entry.value)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${m.windowLabel} • ${m.productRequirement}'),
                            subtitle: Text(
                              '${m.widthValue} × ${m.heightValue} ${m.unit} '
                              '(${m.widthMm} × ${m.heightMm} mm) • Mount: ${m.mountType}'
                              '${m.motorized ? ' • Motorized' : ''}',
                            ),
                            trailing: _visit!.isSubmitted
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded),
                                    onPressed: () async {
                                      await ref
                                          .read(fieldVisitRepositoryProvider)
                                          .deleteMeasurement(m.id);
                                      await _loadAll();
                                    },
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

          const SizedBox(height: NikkooSpacing.xl),

          // 3. Fabric, Colour & Finish Selections
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Fabric, Colour & Finish Selections (${_fabrics.length})',
                  style: textTheme.headlineSmall,
                ),
              ),
              if (!_visit!.isSubmitted) ...[
                const SizedBox(width: NikkooSpacing.sm),
                NikkooSecondaryButton(
                  label: 'Add Fabric Selection',
                  icon: Icons.palette_outlined,
                  onPressed: _openAddFabricDialog,
                ),
              ],
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          if (_fabrics.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(NikkooSpacing.lg),
                child: Text('No fabric or finish selections added yet.'),
              ),
            )
          else
            for (final f in _fabrics)
              Padding(
                padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                child: Card(
                  child: ListTile(
                    title: Text('${f.roomName} • ${f.fabricName ?? 'Selected Fabric'}'),
                    subtitle: Text(
                      'Colour: ${f.colourPreference ?? '-'} • Finish: ${f.finishPreference ?? '-'} • Lining: ${f.liningType}',
                    ),
                    trailing: _visit!.isSubmitted
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await ref
                                  .read(fieldVisitRepositoryProvider)
                                  .deleteFabricSelection(f.id);
                              await _loadAll();
                            },
                          ),
                  ),
                ),
              ),

          const SizedBox(height: NikkooSpacing.xl),

          // 4. Customer Preferences, Budget, Remarks & Photos
          Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Visit Notes, Budget & Site Photos', style: textTheme.titleLarge),
                  const SizedBox(height: NikkooSpacing.md),
                  NikkooTextField(
                    label: 'Customer Preferences',
                    controller: _preferencesCtrl,
                    enabled: !_visit!.isSubmitted,
                    hintText: 'Preferred light filtering, wave pleats, or privacy needs',
                    maxLines: 2,
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                  NikkooTextField(
                    label: 'Budget Expectations',
                    controller: _budgetCtrl,
                    enabled: !_visit!.isSubmitted,
                    hintText: 'e.g., ₹75,000 – ₹1,00,000 across living + 2 bedrooms',
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                  NikkooTextField(
                    label: 'Surveyor Remarks',
                    controller: _remarksCtrl,
                    enabled: !_visit!.isSubmitted,
                    hintText: 'Ceiling pelmet depth, scaffolding, or electrical points',
                    maxLines: 3,
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                  Wrap(
                    spacing: NikkooSpacing.sm,
                    runSpacing: NikkooSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!_visit!.isSubmitted)
                        NikkooSecondaryButton(
                          label: 'Upload Site Photos',
                          icon: Icons.add_a_photo_outlined,
                          onPressed: _busy ? null : _uploadSitePhotos,
                        ),
                      Text(
                        'Site Photos Attached: ${_visit!.sitePhotoKeys.length}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: NikkooSpacing.lg),
                  if (!_visit!.isSubmitted)
                    Wrap(
                      spacing: NikkooSpacing.sm,
                      runSpacing: NikkooSpacing.sm,
                      children: [
                        NikkooSecondaryButton(
                          label: 'Save Notes & Preferences',
                          onPressed: _busy ? null : _saveNotes,
                        ),
                        NikkooPrimaryButton(
                          label: 'Mark Visit Completed',
                          icon: Icons.check_circle_outline_rounded,
                          isLoading: _busy,
                          onPressed: _completeVisit,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AddMeasurementDialog extends ConsumerStatefulWidget {
  const _AddMeasurementDialog({required this.siteVisitId});

  final String siteVisitId;

  @override
  ConsumerState<_AddMeasurementDialog> createState() =>
      _AddMeasurementDialogState();
}

class _AddMeasurementDialogState extends ConsumerState<_AddMeasurementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _roomCtrl = TextEditingController(text: 'Living Room');
  final _windowCtrl = TextEditingController(text: 'Window 1');
  final _widthCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _productReq = 'Curtains';
  String _unit = 'INCHES';
  String _mountType = 'OUTSIDE';
  bool _motorized = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _roomCtrl.dispose();
    _windowCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(fieldVisitRepositoryProvider).createMeasurement(
            siteVisitId: widget.siteVisitId,
            roomName: _roomCtrl.text.trim(),
            windowLabel: _windowCtrl.text.trim(),
            productRequirement: _productReq,
            widthValue: double.parse(_widthCtrl.text.trim()),
            heightValue: double.parse(_heightCtrl.text.trim()),
            unit: _unit,
            mountType: _mountType,
            motorized: _motorized,
            notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          );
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
    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add Room Window Measurement',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: NikkooSpacing.md),
                NikkooTextField(
                  label: 'Room Name',
                  controller: _roomCtrl,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter room name' : null,
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooTextField(
                  label: 'Window Label',
                  controller: _windowCtrl,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter window label' : null,
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooDropdownField<String>(
                  label: 'Product Requirement',
                  value: _productReq,
                  items: const [
                    DropdownMenuItem(value: 'Curtains', child: Text('Curtains')),
                    DropdownMenuItem(value: 'Roman blinds', child: Text('Roman blinds')),
                    DropdownMenuItem(value: 'PVC blinds', child: Text('PVC blinds')),
                    DropdownMenuItem(value: 'Wooden blinds', child: Text('Wooden blinds')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _productReq = v);
                  },
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooResponsiveGrid(
                  maxColumns: 3,
                  spacing: NikkooSpacing.sm,
                  children: [
                    NikkooTextField(
                      label: 'Width',
                      controller: _widthCtrl,
                      keyboardType: TextInputType.number,
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0
                          ? 'Invalid width'
                          : null,
                    ),
                    NikkooTextField(
                      label: 'Height',
                      controller: _heightCtrl,
                      keyboardType: TextInputType.number,
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0
                          ? 'Invalid height'
                          : null,
                    ),
                    NikkooDropdownField<String>(
                      label: 'Unit',
                      value: _unit,
                      items: const [
                        DropdownMenuItem(value: 'MM', child: Text('mm')),
                        DropdownMenuItem(value: 'CM', child: Text('cm')),
                        DropdownMenuItem(value: 'INCHES', child: Text('inches')),
                        DropdownMenuItem(value: 'FEET', child: Text('feet')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _unit = v);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooDropdownField<String>(
                  label: 'Mount Type',
                  value: _mountType,
                  items: const [
                    DropdownMenuItem(value: 'OUTSIDE', child: Text('Outside Wall')),
                    DropdownMenuItem(value: 'INSIDE', child: Text('Inside Recess')),
                    DropdownMenuItem(value: 'CEILING', child: Text('Ceiling Track')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _mountType = v);
                  },
                ),
                SwitchListTile(
                  value: _motorized,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Motorized Track / Lift'),
                  onChanged: (val) => setState(() => _motorized = val),
                ),
                NikkooTextField(label: 'Notes', controller: _notesCtrl),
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
                      label: 'Save Measurement',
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

class _AddFabricDialog extends ConsumerStatefulWidget {
  const _AddFabricDialog({
    required this.siteVisitId,
    required this.measurements,
  });

  final String siteVisitId;
  final List<RoomMeasurementRecord> measurements;

  @override
  ConsumerState<_AddFabricDialog> createState() => _AddFabricDialogState();
}

class _AddFabricDialogState extends ConsumerState<_AddFabricDialog> {
  final _formKey = GlobalKey<FormState>();
  final _roomCtrl = TextEditingController(text: 'Living Room');
  final _fabricCtrl = TextEditingController();
  final _colourCtrl = TextEditingController();
  final _finishCtrl = TextEditingController();
  String _lining = 'NONE';
  String? _measurementId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _roomCtrl.dispose();
    _fabricCtrl.dispose();
    _colourCtrl.dispose();
    _finishCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(fieldVisitRepositoryProvider).createFabricSelection(
            siteVisitId: widget.siteVisitId,
            measurementId: _measurementId,
            roomName: _roomCtrl.text.trim(),
            fabricName: _fabricCtrl.text.trim(),
            colourPreference: _colourCtrl.text.trim(),
            finishPreference: _finishCtrl.text.trim(),
            liningType: _lining,
          );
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
    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add Fabric, Colour & Finish',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: NikkooSpacing.md),
                NikkooTextField(
                  label: 'Room Name',
                  controller: _roomCtrl,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter room' : null,
                ),
                const SizedBox(height: NikkooSpacing.sm),
                if (widget.measurements.isNotEmpty) ...[
                  NikkooDropdownField<String?>(
                    label: 'Associated Window (Optional)',
                    value: _measurementId,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('General room selection'),
                      ),
                      for (final m in widget.measurements)
                        DropdownMenuItem<String?>(
                          value: m.id,
                          child: Text('${m.roomName} — ${m.windowLabel}'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _measurementId = v),
                  ),
                  const SizedBox(height: NikkooSpacing.sm),
                ],
                NikkooTextField(
                  label: 'Fabric / Product Name',
                  controller: _fabricCtrl,
                  hintText: 'e.g., Cloud Linen Sheer Curtain',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter fabric name' : null,
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooTextField(
                  label: 'Colour',
                  controller: _colourCtrl,
                  hintText: 'e.g., Warm Ivory / Sage Leaf',
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooTextField(
                  label: 'Finish',
                  controller: _finishCtrl,
                  hintText: 'e.g., Matte Slub Weave',
                ),
                const SizedBox(height: NikkooSpacing.sm),
                NikkooDropdownField<String>(
                  label: 'Lining Type',
                  value: _lining,
                  items: const [
                    DropdownMenuItem(value: 'NONE', child: Text('None / Unlined')),
                    DropdownMenuItem(value: 'COTTON', child: Text('Cotton Lining')),
                    DropdownMenuItem(value: 'BLACKOUT', child: Text('Blackout Lining')),
                    DropdownMenuItem(value: 'THERMAL', child: Text('Thermal Lining')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _lining = v);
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
                      label: 'Save Selection',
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
