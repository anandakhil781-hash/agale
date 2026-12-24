import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_form_fields.dart';
import '../../../core/widgets/nikkoo_loading_state.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/models/catalog_models.dart';
import '../../../shared/services/catalog_repository.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';
import '../../../shared/widgets/nikkoo_product_card.dart';
import '../../../shared/widgets/sample_badge.dart';

/// Structured cross-category catalogue browser driven by [catalogRepositoryProvider].
class CataloguePage extends ConsumerStatefulWidget {
  const CataloguePage({super.key});

  @override
  ConsumerState<CataloguePage> createState() => _CataloguePageState();
}

class _CataloguePageState extends ConsumerState<CataloguePage> {
  String? _selectedCategory;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final filter = CatalogFilter(
      category: _selectedCategory,
      searchQuery: _searchQuery,
    );
    final productsAsync = ref.watch(catalogProductsProvider(filter));

    return Column(
      children: [
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NikkooSectionHeading(
                  eyebrow: 'Catalogue',
                  eyebrowColor: NikkooColors.pastelPink,
                  title: 'Browse Curtains & Window Blinds',
                  subtitle:
                      'Filter active sample products by category, material, or fabric style. Select any item for complete details.',
                  trailing: SampleContentBadge(label: 'Sample Catalogue Dataset'),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: NikkooTextField(
                    label: 'Search catalogue',
                    hintText: 'Search by fabric, colour, or blind type...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    onChanged: (value) => setState(() => _searchQuery = value),
                  ),
                ),
                const SizedBox(height: NikkooSpacing.md),
                categoriesAsync.when(
                  data: (categories) => Wrap(
                    spacing: NikkooSpacing.xs,
                    runSpacing: NikkooSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('All Categories'),
                        selected: _selectedCategory == null,
                        selectedColor: NikkooColors.pastelPink,
                        backgroundColor: NikkooColors.softCream,
                        side: const BorderSide(color: NikkooColors.border),
                        onSelected: (_) => setState(() => _selectedCategory = null),
                      ),
                      for (final cat in categories)
                        ChoiceChip(
                          label: Text(cat.name),
                          selected: _selectedCategory == cat.slug,
                          selectedColor: NikkooColors.pastelPink,
                          backgroundColor: NikkooColors.softCream,
                          side: const BorderSide(color: NikkooColors.border),
                          onSelected: (_) => setState(() => _selectedCategory = cat.slug),
                        ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: NikkooSpacing.xl),
                productsAsync.when(
                  loading: () => const NikkooLoadingState(message: 'Loading catalogue...'),
                  error: (err, _) => NikkooErrorState(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(catalogProductsProvider(filter)),
                  ),
                  data: (products) {
                    if (products.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(NikkooSpacing.xl),
                        decoration: BoxDecoration(
                          color: NikkooColors.softCream,
                          borderRadius: BorderRadius.circular(NikkooRadii.md),
                          border: Border.all(color: NikkooColors.border),
                        ),
                        child: const Text(
                          'No matching active products found. Try clearing your filter or search term.',
                        ),
                      );
                    }

                    return NikkooResponsiveGrid(
                      children: [
                        for (final product in products)
                          NikkooProductCard.fromCatalogProduct(
                            product,
                            onTap: () => context.go(
                              AppRoutes.productDetailPath(product.slug),
                            ),
                          ),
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
