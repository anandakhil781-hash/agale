import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_form_fields.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/services/external_link_service.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';
import '../../../shared/widgets/sample_badge.dart';

/// Contact Us page with studio contact details, WhatsApp shortcut, and enquiry form.
class ContactPage extends ConsumerStatefulWidget {
  const ContactPage({super.key});

  @override
  ConsumerState<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends ConsumerState<ContactPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NikkooSectionHeading(
                  eyebrow: 'Contact Us',
                  eyebrowColor: NikkooColors.softSkyBlue,
                  title: 'Let’s Talk About Your Windows',
                  subtitle:
                      'Questions about fabrics, blackout options, or scheduling a home visit? Reach us directly or send a quick message below.',
                ),
                const SizedBox(height: NikkooSpacing.xl),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 820;

                    final infoPanel = Card(
                      color: NikkooColors.softCream,
                      child: Padding(
                        padding: const EdgeInsets.all(NikkooSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SampleContentBadge(label: 'Sample Studio Details'),
                            const SizedBox(height: NikkooSpacing.md),
                            Text('Nikkoo Curtains Studio', style: textTheme.headlineSmall),
                            const SizedBox(height: NikkooSpacing.md),
                            _ContactRow(
                              icon: Icons.location_on_outlined,
                              label: 'Service Region',
                              value: AppConstants.showroomCity,
                            ),
                            _ContactRow(
                              icon: Icons.phone_outlined,
                              label: 'Phone & WhatsApp',
                              value: AppConstants.contactPhone,
                            ),
                            _ContactRow(
                              icon: Icons.mail_outline_rounded,
                              label: 'Email',
                              value: AppConstants.contactEmail,
                            ),
                            const _ContactRow(
                              icon: Icons.schedule_rounded,
                              label: 'Consultation Hours',
                              value: 'Mon – Sun • 10:00 AM – 7:00 PM',
                            ),
                            const SizedBox(height: NikkooSpacing.md),
                            Wrap(
                              spacing: NikkooSpacing.sm,
                              runSpacing: NikkooSpacing.sm,
                              children: [
                                NikkooPrimaryButton(
                                  label: 'Chat on WhatsApp',
                                  icon: Icons.chat_rounded,
                                  backgroundColor: NikkooColors.sageGreen,
                                  foregroundColor: NikkooColors.charcoal,
                                  onPressed: () => ref
                                      .read(externalLinkServiceProvider)
                                      .openWhatsAppEnquiry(),
                                ),
                                NikkooSecondaryButton(
                                  label: 'Email Studio',
                                  icon: Icons.mail_outline_rounded,
                                  pastelBackground: NikkooColors.warmWhite,
                                  onPressed: () => ref
                                      .read(externalLinkServiceProvider)
                                      .openEmail(subject: 'Nikkoo Curtains Enquiry'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );

                    final formPanel = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(NikkooSpacing.lg),
                        child: _submitted
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SampleContentBadge(
                                    label: 'Preview Confirmation',
                                    backgroundColor: NikkooColors.sageGreen,
                                  ),
                                  const SizedBox(height: NikkooSpacing.md),
                                  Text(
                                    'Thank you, ${_nameController.text.trim()}!',
                                    style: textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: NikkooSpacing.xs),
                                  Text(
                                    'Your message preview has been captured. Backend enquiry submission & automated WhatsApp notifications will be connected in upcoming phases.',
                                    style: textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: NikkooSpacing.lg),
                                  NikkooSecondaryButton(
                                    label: 'Send Another Enquiry',
                                    onPressed: () => setState(() => _submitted = false),
                                  ),
                                ],
                              )
                            : Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Send an Enquiry', style: textTheme.headlineSmall),
                                    const SizedBox(height: NikkooSpacing.md),
                                    NikkooTextField(
                                      label: 'Full Name',
                                      controller: _nameController,
                                      hintText: 'Your name',
                                      validator: (v) => (v == null || v.trim().isEmpty)
                                          ? 'Please enter your name'
                                          : null,
                                    ),
                                    const SizedBox(height: NikkooSpacing.md),
                                    NikkooTextField(
                                      label: 'Phone / WhatsApp',
                                      controller: _phoneController,
                                      hintText: '+91 98000 00000',
                                      keyboardType: TextInputType.phone,
                                      validator: (v) => (v == null || v.trim().length < 7)
                                          ? 'Please enter a valid phone number'
                                          : null,
                                    ),
                                    const SizedBox(height: NikkooSpacing.md),
                                    NikkooTextField(
                                      label: 'Email (Optional)',
                                      controller: _emailController,
                                      hintText: 'you@example.com',
                                      keyboardType: TextInputType.emailAddress,
                                    ),
                                    const SizedBox(height: NikkooSpacing.md),
                                    NikkooTextField(
                                      label: 'How can we help?',
                                      controller: _messageController,
                                      hintText: 'Tell us about your rooms, windows, or preferred fabrics',
                                      maxLines: 4,
                                      validator: (v) => (v == null || v.trim().isEmpty)
                                          ? 'Please enter your message'
                                          : null,
                                    ),
                                    const SizedBox(height: NikkooSpacing.lg),
                                    NikkooPrimaryButton(
                                      label: 'Send Enquiry',
                                      expanded: true,
                                      onPressed: _handleSubmit,
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    );

                    if (!isWide) {
                      return Column(
                        children: [
                          infoPanel,
                          const SizedBox(height: NikkooSpacing.lg),
                          formPanel,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: infoPanel),
                        const SizedBox(width: NikkooSpacing.lg),
                        Expanded(flex: 6, child: formPanel),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const NikkooAppointmentBanner(),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: NikkooSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: NikkooColors.charcoal),
          const SizedBox(width: NikkooSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodySmall),
                Text(value, style: textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
