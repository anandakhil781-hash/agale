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
import '../../models/admin_models.dart';
import '../../services/admin_repository.dart';
import '../models/quotation_models.dart';
import '../services/quotation_repository.dart';

/// Admin Quotations directory with status filters, search, version tags, and builder navigation.
class AdminQuotationsPage extends ConsumerStatefulWidget {
  const AdminQuotationsPage({super.key});

  @override
  ConsumerState<AdminQuotationsPage> createState() =>
      _AdminQuotationsPageState();
}

class _AdminQuotationsPageState extends ConsumerState<AdminQuotationsPage> {
  static const List<String> _statuses = <String>[
    '',
    'DRAFT',
    'SENT',
    'VIEWED',
    'APPROVED',
    'REJECTED',
    'EXPIRED',
  ];

  bool _loading = true;
  String? _error;
  String _statusFilter = '';
  final _searchCtrl = TextEditingController();
  List<QuotationModel> _quotations = const <QuotationModel>[];
  Map<String, AdminCustomer> _customersById = const <String, AdminCustomer>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final quoteRepo = ref.read(quotationRepositoryProvider);
      final adminRepo = ref.read(adminRepositoryProvider);
      final results = await Future.wait<dynamic>([
        quoteRepo.listQuotations(
          status: _statusFilter.isEmpty ? null : _statusFilter,
          search: _searchCtrl.text.trim(),
        ),
        adminRepo.listCustomers(limit: 100),
      ]);
      final quotesPage = results[0] as PaginatedAdminList<QuotationModel>;
      final customersPage = results[1] as PaginatedAdminList<AdminCustomer>;
      if (!mounted) return;
      setState(() {
        _quotations = quotesPage.items;
        _customersById = <String, AdminCustomer>{
          for (final c in customersPage.items) c.id: c,
        };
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

  Color _statusBg(String status) {
    switch (status) {
      case 'APPROVED':
        return NikkooColors.sageGreen;
      case 'SENT':
      case 'VIEWED':
        return NikkooColors.softSkyBlue;
      case 'REJECTED':
      case 'EXPIRED':
        return NikkooColors.pastelPink;
      default:
        return NikkooColors.butterYellow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NikkooSectionHeading(
          eyebrow: 'Pricing & Proposals',
          eyebrowColor: NikkooColors.lavender,
          title: 'Quotations',
          subtitle:
              'Build itemised quotes, manage versions, share PDFs via WhatsApp or Email, and convert approved quotes to orders.',
          trailing: Wrap(
            spacing: NikkooSpacing.sm,
            runSpacing: NikkooSpacing.sm,
            children: [
              NikkooSecondaryButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                onPressed: _load,
              ),
              NikkooPrimaryButton(
                label: 'New Quotation',
                icon: Icons.add_rounded,
                onPressed: () => context.go(AppRoutes.adminQuotationNew),
              ),
            ],
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(NikkooSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: NikkooSpacing.sm,
                  runSpacing: NikkooSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      child: NikkooTextField(
                        controller: _searchCtrl,
                        label: 'Search Quotation # or notes',
                        hintText: 'e.g. NK-Q-2026',
                      ),
                    ),
                    NikkooSecondaryButton(
                      label: 'Search',
                      icon: Icons.search_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
                const SizedBox(height: NikkooSpacing.sm),
                Wrap(
                  spacing: NikkooSpacing.xs,
                  runSpacing: NikkooSpacing.xs,
                  children: [
                    for (final s in _statuses)
                      ChoiceChip(
                        label: Text(s.isEmpty ? 'All' : s),
                        selected: _statusFilter == s,
                        onSelected: (_) {
                          setState(() => _statusFilter = s);
                          _load();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: NikkooSpacing.lg),
        if (_loading)
          const NikkooLoadingState(message: 'Loading quotations...')
        else if (_error != null)
          NikkooErrorState(message: _error!, onRetry: _load)
        else if (_quotations.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No quotations found.', style: textTheme.titleMedium),
                  const SizedBox(height: NikkooSpacing.xs),
                  Text(
                    'Create your first itemised quotation with measurements, fabric details, GST, and validity.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                  NikkooPrimaryButton(
                    label: 'Create First Quotation',
                    icon: Icons.add_rounded,
                    onPressed: () => context.go(AppRoutes.adminQuotationNew),
                  ),
                ],
              ),
            ),
          )
        else
          for (final quote in _quotations)
            Padding(
              padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(NikkooSpacing.md),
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
                                      '${quote.quoteNumber} • v${quote.version}',
                                      style: textTheme.titleMedium,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: NikkooSpacing.sm,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusBg(quote.status),
                                        borderRadius: BorderRadius.circular(
                                          NikkooRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        quote.status,
                                        style: textTheme.labelMedium,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Customer: ${_customersById[quote.customerId]?.fullName ?? quote.customerId} • ${quote.items.length} item(s)',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                QuotationMoney.formatMinor(quote.totalMinor),
                                style: textTheme.titleMedium,
                              ),
                              Text(
                                'Taxable ${QuotationMoney.formatMinor(quote.taxableValueMinor)} + GST ${quote.gstRatePercent.toStringAsFixed(0)}%',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: NikkooSpacing.sm),
                      Wrap(
                        spacing: NikkooSpacing.sm,
                        runSpacing: NikkooSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (quote.validUntil != null)
                            Chip(
                              label: Text('Valid until ${quote.validUntil}'),
                            ),
                          if (quote.sharedChannel != null)
                            Chip(
                              label: Text('Shared via ${quote.sharedChannel}'),
                            ),
                          NikkooSecondaryButton(
                            label: 'View & PDF / Share',
                            icon: Icons.open_in_new_rounded,
                            onPressed: () => context.go(
                              AppRoutes.adminQuotationDetailPath(quote.id),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
