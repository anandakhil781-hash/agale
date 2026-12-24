import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_form_fields.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/services/analytics_service.dart';
import '../../../shared/services/external_link_service.dart';
import '../models/booking_models.dart';
import '../services/booking_service.dart';
import '../utils/booking_validators.dart';
import 'booking_controller.dart';

/// Free Home Consultation Booking experience backed by `/api/bookings`.
class BookingPage extends ConsumerStatefulWidget {
  const BookingPage({super.key});

  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  final _formKey = GlobalKey<FormState>();

  // Personal details
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();
  bool _sameAsMobile = true;

  // Property details
  final _locationController = TextEditingController();
  final _addressController = TextEditingController();
  DwellingTypeOption _dwellingType = DwellingTypeOption.apartment;
  HomeStageOption _homeStage = HomeStageOption.existingHouse;
  int _roomCount = 3;

  // Product requirements
  final Set<String> _selectedProducts = <String>{'Curtains'};

  // Appointment details
  DateTime _preferredDate = DateTime.now().add(const Duration(days: 2));
  String _selectedSlot = _timeSlots.first;
  final _commentsController = TextEditingController();

  // Optional details
  String _budgetOption = _budgetOptions.first;
  final _designRefsController = TextEditingController();

  // Privacy & consent
  bool _consentAccepted = false;
  bool _formStartedTracked = false;
  String? _localValidationNotice;

  // Reference lookup
  final _lookupController = TextEditingController();
  bool _lookupBusy = false;
  String? _lookupError;
  BookingConfirmation? _lookupResult;

  static const List<String> _productOptions = <String>[
    'Curtains',
    'Roman blinds',
    'PVC blinds',
    'Wooden blinds',
    'Multiple products',
    'Not sure yet',
  ];

  static const List<String> _timeSlots = <String>[
    'Morning (10:00 AM - 12:30 PM)',
    'Afternoon (1:30 PM - 4:00 PM)',
    'Evening (4:30 PM - 7:00 PM)',
  ];

  static const List<String> _budgetOptions = <String>[
    'Prefer to discuss during visit',
    'Under ₹25,000',
    '₹25,000 – ₹60,000',
    '₹60,000 – ₹1,20,000',
    '₹1,20,000+',
  ];

  @override
  void initState() {
    super.initState();
    _mobileController.addListener(_syncWhatsappIfLinked);
    _nameController.addListener(_trackFormStartOnce);
    _mobileController.addListener(_trackFormStartOnce);
  }

  void _trackFormStartOnce() {
    if (_formStartedTracked) return;
    if (_nameController.text.trim().isNotEmpty ||
        _mobileController.text.trim().isNotEmpty) {
      _formStartedTracked = true;
      ref.read(analyticsServiceProvider).trackEvent(
        eventType: 'BOOKING_FORM_START',
        path: '/book-consultation',
      );
    }
  }

  void _syncWhatsappIfLinked() {
    if (_sameAsMobile && _whatsappController.text != _mobileController.text) {
      _whatsappController.text = _mobileController.text;
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_trackFormStartOnce);
    _mobileController.removeListener(_trackFormStartOnce);
    _mobileController.removeListener(_syncWhatsappIfLinked);
    _nameController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _addressController.dispose();
    _commentsController.dispose();
    _designRefsController.dispose();
    _lookupController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _preferredDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _preferredDate = picked);
    }
  }

  Future<void> _pickRoomPhotos() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final drafts = <RoomPhotoDraft>[];
    for (final file in result.files) {
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) continue;
      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${file.name} exceeds the 5 MB limit and was skipped.')),
        );
        continue;
      }

      final ext = (file.extension ?? '').toLowerCase();
      final mime = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      drafts.add(RoomPhotoDraft(name: file.name, mimeType: mime, bytes: bytes));
    }

    if (drafts.isNotEmpty) {
      ref.read(bookingControllerProvider.notifier).addPhotos(drafts);
    }
  }

  String _isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _readableDate(DateTime date) {
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _handleSubmit() async {
    setState(() => _localValidationNotice = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _localValidationNotice = 'Please fix the highlighted required fields.');
      return;
    }

    if (_selectedProducts.isEmpty) {
      setState(() => _localValidationNotice = 'Please select at least one product option.');
      return;
    }

    if (!_consentAccepted) {
      setState(() => _localValidationNotice = 'Please accept the privacy and consultation consent checkbox.');
      return;
    }

    final payload = BookingRequestPayload(
      fullName: _nameController.text,
      mobileNumber: _mobileController.text,
      whatsappNumber: _sameAsMobile ? _mobileController.text : _whatsappController.text,
      email: _emailController.text,
      propertyLocation: _locationController.text,
      completeAddress: _addressController.text,
      dwellingType: _dwellingType,
      homeStage: _homeStage,
      roomCount: _roomCount,
      productInterests: _selectedProducts.toList(),
      preferredDate: _isoDate(_preferredDate),
      preferredTimeSlot: _selectedSlot,
      additionalComments: _commentsController.text,
      approximateBudget: _budgetOption,
      designReferences: _designRefsController.text,
      consentAccepted: _consentAccepted,
    );

    await ref.read(bookingControllerProvider.notifier).submit(payload);
  }

  Future<void> _handleLookup() async {
    final refCode = _lookupController.text.trim().toUpperCase();
    if (refCode.isEmpty) return;

    setState(() {
      _lookupBusy = true;
      _lookupError = null;
      _lookupResult = null;
    });

    try {
      final result = await ref.read(bookingServiceProvider).lookupByReference(refCode);
      if (!mounted) return;
      setState(() {
        _lookupBusy = false;
        _lookupResult = result;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _lookupBusy = false;
        _lookupError = err is AppException ? err.message : err.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final submission = ref.watch(bookingControllerProvider);

    return NikkooFadeSlideIn(
      child: NikkooResponsiveContainer(
        verticalPadding: NikkooSpacing.xl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const NikkooSectionHeading(
              eyebrow: 'Free Home Consultation',
              eyebrowColor: NikkooColors.pastelPink,
              title: 'Book a Free Home Appointment',
              subtitle:
                  'Your home consultation and measurement appointment is completely free. Our team will visit your location, understand your requirements and help you choose the right products.',
            ),
            const SizedBox(height: NikkooSpacing.xl),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;

                final mainCard = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(NikkooSpacing.xl),
                    child: submission.status == BookingStepStatus.confirmed &&
                            submission.confirmation != null
                        ? _buildConfirmationView(textTheme, submission.confirmation!)
                        : _buildFormView(textTheme, submission),
                  ),
                );

                final sideColumn = Column(
                  children: [
                    _buildVisitInfoCard(textTheme),
                    const SizedBox(height: NikkooSpacing.lg),
                    _buildReferenceLookupCard(textTheme),
                  ],
                );

                if (!isWide) {
                  return Column(
                    children: [
                      mainCard,
                      const SizedBox(height: NikkooSpacing.lg),
                      sideColumn,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: mainCard),
                    const SizedBox(width: NikkooSpacing.lg),
                    Expanded(flex: 4, child: sideColumn),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormView(TextTheme textTheme, BookingSubmissionState submission) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Personal Details
          Text('1. Personal Details', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.md),
          NikkooTextField(
            label: 'Full Name *',
            controller: _nameController,
            hintText: 'e.g., Ananya Rao',
            validator: (v) => BookingValidators.validateRequired(v, 'Full name'),
          ),
          const SizedBox(height: NikkooSpacing.md),
          NikkooResponsiveGrid(
            maxColumns: 2,
            spacing: NikkooSpacing.md,
            children: [
              NikkooTextField(
                label: 'Mobile Number *',
                controller: _mobileController,
                hintText: '10-digit Indian mobile (e.g., 9876543210)',
                keyboardType: TextInputType.phone,
                validator: (v) => BookingValidators.validateIndianMobile(v),
              ),
              NikkooTextField(
                label: 'WhatsApp Number *',
                controller: _whatsappController,
                hintText: '10-digit WhatsApp number',
                keyboardType: TextInputType.phone,
                enabled: !_sameAsMobile,
                validator: (v) => BookingValidators.validateIndianMobile(
                  _sameAsMobile ? _mobileController.text : v,
                  label: 'WhatsApp number',
                ),
              ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.xs),
          CheckboxListTile(
            value: _sameAsMobile,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'WhatsApp number is the same as my mobile number',
              style: textTheme.bodyMedium,
            ),
            onChanged: (checked) {
              setState(() {
                _sameAsMobile = checked ?? true;
                if (_sameAsMobile) {
                  _whatsappController.text = _mobileController.text;
                }
              });
            },
          ),
          const SizedBox(height: NikkooSpacing.sm),
          NikkooTextField(
            label: 'Email (Optional)',
            controller: _emailController,
            hintText: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            validator: BookingValidators.validateOptionalEmail,
          ),

          const Divider(height: NikkooSpacing.xxl),

          // 2. Property Details
          Text('2. Property Details', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.md),
          NikkooResponsiveGrid(
            maxColumns: 2,
            spacing: NikkooSpacing.md,
            children: [
              NikkooTextField(
                label: 'Property Location *',
                controller: _locationController,
                hintText: 'Locality / Area, City (e.g., Indiranagar, Bengaluru)',
                validator: (v) =>
                    BookingValidators.validateRequired(v, 'Property location'),
              ),
              NikkooDropdownField<int>(
                label: 'Number of Rooms *',
                value: _roomCount,
                items: [
                  for (var i = 1; i <= 15; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(i == 1 ? '1 Room' : '$i Rooms'),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _roomCount = v);
                },
              ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          NikkooTextField(
            label: 'Complete Address *',
            controller: _addressController,
            hintText: 'Flat/House number, building/society name, street, landmark',
            maxLines: 3,
            validator: (v) {
              final req = BookingValidators.validateRequired(v, 'Complete address');
              if (req != null) return req;
              if (v!.trim().length < 8) {
                return 'Please enter your complete street or apartment address';
              }
              return null;
            },
          ),
          const SizedBox(height: NikkooSpacing.md),
          Text('Property Category *', style: textTheme.labelLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final option in DwellingTypeOption.values)
                ChoiceChip(
                  label: Text(option.label),
                  selected: _dwellingType == option,
                  selectedColor: NikkooColors.pastelPink,
                  backgroundColor: NikkooColors.softCream,
                  side: const BorderSide(color: NikkooColors.border),
                  onSelected: (_) => setState(() => _dwellingType = option),
                ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          Text('Home Stage *', style: textTheme.labelLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final stage in HomeStageOption.values)
                ChoiceChip(
                  label: Text(stage.label),
                  selected: _homeStage == stage,
                  selectedColor: NikkooColors.lavender,
                  backgroundColor: NikkooColors.softCream,
                  side: const BorderSide(color: NikkooColors.border),
                  onSelected: (_) => setState(() => _homeStage = stage),
                ),
            ],
          ),

          const Divider(height: NikkooSpacing.xxl),

          // 3. Product Requirements
          Text('3. Product Requirements *', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Text(
            'Select all categories you would like our consultant to bring swatches for.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: NikkooSpacing.sm),
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final option in _productOptions)
                FilterChip(
                  label: Text(option),
                  selected: _selectedProducts.contains(option),
                  selectedColor: NikkooColors.sageGreen,
                  backgroundColor: NikkooColors.softCream,
                  side: const BorderSide(color: NikkooColors.border),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedProducts.add(option);
                      } else {
                        _selectedProducts.remove(option);
                      }
                    });
                  },
                ),
            ],
          ),

          const Divider(height: NikkooSpacing.xxl),

          // 4. Appointment Details
          Text('4. Appointment Details *', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: NikkooSpacing.md,
              vertical: NikkooSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: NikkooColors.softCream,
              borderRadius: BorderRadius.circular(NikkooRadii.sm),
              border: Border.all(color: NikkooColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Preferred Date: ${_readableDate(_preferredDate)}',
                    style: textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                  label: const Text('Choose Date'),
                ),
              ],
            ),
          ),
          const SizedBox(height: NikkooSpacing.md),
          Text('Preferred Time Slot *', style: textTheme.labelLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Wrap(
            spacing: NikkooSpacing.xs,
            runSpacing: NikkooSpacing.xs,
            children: [
              for (final slot in _timeSlots)
                ChoiceChip(
                  label: Text(slot),
                  selected: _selectedSlot == slot,
                  selectedColor: NikkooColors.butterYellow,
                  backgroundColor: NikkooColors.softCream,
                  side: const BorderSide(color: NikkooColors.border),
                  onSelected: (_) => setState(() => _selectedSlot = slot),
                ),
            ],
          ),
          const SizedBox(height: NikkooSpacing.md),
          NikkooTextField(
            label: 'Additional Comments (Optional)',
            controller: _commentsController,
            hintText: 'Blackout needs, ceiling track preference, or society entry notes',
            maxLines: 2,
          ),

          const Divider(height: NikkooSpacing.xxl),

          // 5. Optional Details
          Text('5. Optional Details', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.md),
          NikkooDropdownField<String>(
            label: 'Approximate Budget (Optional)',
            value: _budgetOption,
            items: [
              for (final b in _budgetOptions)
                DropdownMenuItem<String>(value: b, child: Text(b)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _budgetOption = v);
            },
          ),
          const SizedBox(height: NikkooSpacing.md),
          NikkooTextField(
            label: 'Interior Design References (Optional)',
            controller: _designRefsController,
            hintText: 'Share colour themes, Pinterest notes, or room mood preferences',
            maxLines: 2,
          ),
          const SizedBox(height: NikkooSpacing.md),
          Text('Room Photographs (Optional, up to 5 images)', style: textTheme.labelLarge),
          const SizedBox(height: NikkooSpacing.xs),
          Wrap(
            spacing: NikkooSpacing.sm,
            runSpacing: NikkooSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              NikkooSecondaryButton(
                label: 'Upload Room Photos',
                icon: Icons.add_photo_alternate_outlined,
                pastelBackground: NikkooColors.softCream,
                onPressed: submission.photos.length >= 5 || submission.isBusy
                    ? null
                    : _pickRoomPhotos,
              ),
              Text(
                '${submission.photos.length}/5 selected (JPEG, PNG, WEBP • max 5 MB each)',
                style: textTheme.bodySmall,
              ),
            ],
          ),
          if (submission.photos.isNotEmpty) ...[
            const SizedBox(height: NikkooSpacing.sm),
            Wrap(
              spacing: NikkooSpacing.sm,
              runSpacing: NikkooSpacing.sm,
              children: [
                for (var i = 0; i < submission.photos.length; i++)
                  Stack(
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(NikkooRadii.sm),
                          border: Border.all(color: NikkooColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.memory(
                          submission.photos[i].bytes,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: InkWell(
                          onTap: () => ref
                              .read(bookingControllerProvider.notifier)
                              .removePhotoAt(i),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: NikkooColors.charcoal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: NikkooColors.warmWhite,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],

          const Divider(height: NikkooSpacing.xxl),

          // 6. Privacy & Consent
          Material(
            color: NikkooColors.softCream,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NikkooRadii.sm),
              side: const BorderSide(color: NikkooColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.md),
              child: CheckboxListTile(
                value: _consentAccepted,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Privacy & Consultation Consent *',
                  style: textTheme.labelLarge,
                ),
                subtitle: Text(
                  'I agree that Nikkoo Curtains may contact me via phone, WhatsApp, or email to verify slot availability, coordinate the free home visit, and prepare my window quotation. Room photos are stored securely for consultation preparation only.',
                  style: textTheme.bodySmall,
                ),
                onChanged: (val) => setState(() => _consentAccepted = val ?? false),
              ),
            ),
          ),

          if (_localValidationNotice != null) ...[
            const SizedBox(height: NikkooSpacing.md),
            NikkooErrorState(
              title: 'Check required fields',
              message: _localValidationNotice!,
            ),
          ],

          if (submission.status == BookingStepStatus.error &&
              submission.errorMessage != null) ...[
            const SizedBox(height: NikkooSpacing.md),
            NikkooErrorState(
              title: 'Could not submit request',
              message: submission.errorMessage!,
              onRetry: _handleSubmit,
            ),
          ],

          const SizedBox(height: NikkooSpacing.lg),
          NikkooPrimaryButton(
            label: submission.status == BookingStepStatus.uploadingPhotos
                ? 'Uploading room photos...'
                : 'Submit Free Consultation Request',
            icon: Icons.event_available_rounded,
            isLoading: submission.isBusy,
            expanded: true,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationView(
    TextTheme textTheme,
    BookingConfirmation confirmation,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: NikkooSpacing.sm + 2,
            vertical: NikkooSpacing.xxs + 2,
          ),
          decoration: BoxDecoration(
            color: NikkooColors.butterYellow,
            borderRadius: BorderRadius.circular(NikkooRadii.pill),
          ),
          child: Text(
            confirmation.statusLabel.toUpperCase(),
            style: textTheme.labelMedium,
          ),
        ),
        const SizedBox(height: NikkooSpacing.md),
        Text(
          'Appointment Request Received',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: NikkooSpacing.xs),
        Text(
          'Thank you, ${confirmation.fullName}. Our team will check specialist availability for your requested slot and confirm shortly.',
          style: textTheme.bodyLarge?.copyWith(color: NikkooColors.charcoalMuted),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(NikkooSpacing.lg),
          decoration: BoxDecoration(
            color: NikkooColors.sageGreen.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(NikkooRadii.md),
            border: Border.all(color: NikkooColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BOOKING REFERENCE', style: textTheme.labelMedium),
              const SizedBox(height: 4),
              SelectableText(
                confirmation.bookingReference,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: NikkooSpacing.sm),
              Text(
                'Prepared ${confirmation.preparedNotification.channel} notification (${confirmation.preparedNotification.status}) for ${confirmation.preparedNotification.recipientPreview}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(NikkooSpacing.md),
          decoration: BoxDecoration(
            color: NikkooColors.softCream,
            borderRadius: BorderRadius.circular(NikkooRadii.sm),
            border: Border.all(color: NikkooColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Location: ${confirmation.propertyLocation}', style: textTheme.bodyMedium),
              Text('Rooms: ${confirmation.roomCount} • ${confirmation.dwellingType}',
                  style: textTheme.bodyMedium),
              Text('Requested Slot: ${confirmation.preferredDate} • ${confirmation.preferredTimeSlot}',
                  style: textTheme.bodyMedium),
              Text('Products: ${confirmation.productInterests.join(', ')}',
                  style: textTheme.bodyMedium),
              if (confirmation.roomPhotoCount > 0)
                Text('Uploaded Room Photos: ${confirmation.roomPhotoCount}',
                    style: textTheme.bodyMedium),
            ],
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        Wrap(
          spacing: NikkooSpacing.sm,
          runSpacing: NikkooSpacing.sm,
          children: [
            NikkooPrimaryButton(
              label: 'Share Reference on WhatsApp',
              icon: Icons.chat_rounded,
              onPressed: () => ref.read(externalLinkServiceProvider).openWhatsAppEnquiry(
                    message:
                        'Hi Nikkoo Curtains, my consultation request reference is ${confirmation.bookingReference} for ${confirmation.preferredDate} (${confirmation.preferredTimeSlot}).',
                  ),
            ),
            NikkooSecondaryButton(
              label: 'Submit Another Request',
              onPressed: () {
                ref.read(bookingControllerProvider.notifier).reset();
                setState(() => _consentAccepted = false);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVisitInfoCard(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(NikkooSpacing.lg),
      decoration: BoxDecoration(
        color: NikkooColors.softCream,
        borderRadius: BorderRadius.circular(NikkooRadii.md),
        border: Border.all(color: NikkooColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What Your Free Visit Includes', style: textTheme.titleLarge),
          const SizedBox(height: NikkooSpacing.md),
          const _InfoBullet(
            title: 'Real Swatch Books at Home',
            body: 'Compare sheers, blackout fabrics, Roman textures, PVC, and wooden slats in your own daylight.',
          ),
          const _InfoBullet(
            title: 'Exact Room Measurements',
            body: 'Our specialist records window width, ceiling drop, and track/mount clearance.',
          ),
          const _InfoBullet(
            title: 'No Automatic Confirmation Rush',
            body: 'Every slot is checked for specialist availability before confirmation is sent.',
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceLookupCard(TextTheme textTheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NikkooSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Check Booking Status', style: textTheme.titleLarge),
            const SizedBox(height: NikkooSpacing.xs),
            Text(
              'Already submitted a request? Enter your reference (e.g., NK-BK-20261222-A1B2C3).',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: NikkooSpacing.md),
            NikkooTextField(
              label: 'Booking Reference',
              controller: _lookupController,
              hintText: 'NK-BK-YYYYMMDD-XXXXXX',
            ),
            const SizedBox(height: NikkooSpacing.sm),
            NikkooSecondaryButton(
              label: _lookupBusy ? 'Checking...' : 'Check Status',
              expanded: true,
              onPressed: _lookupBusy ? null : _handleLookup,
            ),
            if (_lookupError != null) ...[
              const SizedBox(height: NikkooSpacing.sm),
              Text(
                _lookupError!,
                style: textTheme.bodySmall?.copyWith(color: NikkooColors.error),
              ),
            ],
            if (_lookupResult != null) ...[
              const SizedBox(height: NikkooSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(NikkooSpacing.sm),
                decoration: BoxDecoration(
                  color: NikkooColors.softSkyBlue.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(NikkooRadii.sm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_lookupResult!.bookingReference, style: textTheme.labelLarge),
                    Text(_lookupResult!.statusLabel, style: textTheme.bodySmall),
                    Text(
                      '${_lookupResult!.preferredDate} • ${_lookupResult!.preferredTimeSlot}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  const _InfoBullet({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: NikkooSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 20,
            color: NikkooColors.sageAccent,
          ),
          const SizedBox(width: NikkooSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
