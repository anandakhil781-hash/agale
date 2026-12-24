import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/widgets/nikkoo_buttons.dart';
import '../../core/widgets/nikkoo_error_state.dart';
import '../../core/widgets/nikkoo_loading_state.dart';
import '../../core/widgets/nikkoo_motion.dart';
import '../../core/widgets/nikkoo_responsive_container.dart';
import '../../core/widgets/nikkoo_responsive_image.dart';
import '../../core/widgets/nikkoo_section_heading.dart';
import '../models/catalog_models.dart';
import '../models/customer_showcase_models.dart';
import '../services/catalog_repository.dart';
import '../services/external_link_service.dart';
import 'nikkoo_appointment_banner.dart';
import 'nikkoo_product_card.dart';
import 'sample_badge.dart';

/// Shared data-driven category page combining editorial guides with structured [CatalogProduct] listings.
class ProductCategoryTemplate extends ConsumerStatefulWidget {
  const ProductCategoryTemplate({
    super.key,
    required this.detail,
  });

  final ProductCategoryDetail detail;

  @override
  ConsumerState<ProductCategoryTemplate> createState() =>
      _ProductCategoryTemplateState();
}

class _ProductCategoryTemplateState extends ConsumerState<ProductCategoryTemplate> {
  String? _selectedProductType;

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final textTheme = Theme.of(context).textTheme;
    final allCategoryProductsAsync = ref.watch(
      catalogProductsProvider(CatalogFilter(category: detail.id)),
    );

    return Column(
      children: [
        // 1. Hero Image & Intro Header
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                final heroCard = Container(
                  padding: const EdgeInsets.all(NikkooSpacing.xl),
                  decoration: BoxDecoration(
                    color: detail.accentColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(NikkooRadii.lg),
                    border: Border.all(color: NikkooColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: NikkooSpacing.xs,
                        runSpacing: NikkooSpacing.xs,
                        children: [
                          SampleContentBadge(
                            label: detail.categoryLabel.toUpperCase(),
                            backgroundColor: NikkooColors.warmWhite,
                          ),
                          const SampleContentBadge(label: 'Sample Catalog'),
                        ],
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      Text(detail.title, style: textTheme.displayMedium),
                      const SizedBox(height: NikkooSpacing.sm),
                      Text(
                        detail.heroSubtitle,
                        style: textTheme.bodyLarge?.copyWith(
                          color: NikkooColors.charcoalMuted,
                        ),
                      ),
                      const SizedBox(height: NikkooSpacing.lg),
                      Wrap(
                        spacing: NikkooSpacing.sm,
                        runSpacing: NikkooSpacing.sm,
                        children: [
                          NikkooPrimaryButton(
                            label: 'Book a Free Home Appointment',
                            icon: Icons.calendar_today_rounded,
                            onPressed: () => context.go(AppRoutes.booking),
                          ),
                          NikkooSecondaryButton(
                            label: 'Ask on WhatsApp',
                            icon: Icons.chat_bubble_outline_rounded,
                            pastelBackground: NikkooColors.warmWhite,
                            onPressed: () => ref
                                .read(externalLinkServiceProvider)
                                .openWhatsAppEnquiry(
                                  message:
                                      'Hello Nikkoo Curtains, I would like to see ${detail.categoryLabel} samples at home.',
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                final heroImage = ClipRRect(
                  borderRadius: BorderRadius.circular(NikkooRadii.lg),
                  child: AspectRatio(
                    aspectRatio: isWide ? 1.15 : 16 / 10,
                    child: NikkooResponsiveImage(
                      source: detail.heroImageAsset,
                      altText: detail.title,
                      placeholderColor: detail.accentColor,
                    ),
                  ),
                );

                if (!isWide) {
                  return Column(
                    children: [
                      heroImage,
                      const SizedBox(height: NikkooSpacing.lg),
                      heroCard,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: heroCard),
                    const SizedBox(width: NikkooSpacing.lg),
                    Expanded(flex: 5, child: heroImage),
                  ],
                );
              },
            ),
          ),
        ),

        // 2. Structured Products in Category (Data-Driven via CatalogRepository)
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: allCategoryProductsAsync.when(
            loading: () => const NikkooLoadingState(message: 'Loading products...'),
            error: (err, _) => NikkooErrorState(
              message: err.toString(),
              onRetry: () => ref.invalidate(
                catalogProductsProvider(CatalogFilter(category: detail.id)),
              ),
            ),
            data: (products) {
              final productTypes = products
                  .map((p) => p.productType)
                  .toSet()
                  .toList()
                ..sort();
              final filtered = _selectedProductType == null
                  ? products
                  : products
                      .where((p) => p.productType == _selectedProductType)
                      .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NikkooSectionHeading(
                    eyebrow: 'Catalogue Items',
                    eyebrowColor: detail.accentColor,
                    title: '${detail.categoryLabel} Collection',
                    subtitle:
                        'Select any structured sample item below to inspect materials, finish details, and multi-image gallery.',
                    trailing: NikkooSecondaryButton(
                      label: 'Full Catalogue',
                      onPressed: () => context.go(AppRoutes.catalogue),
                    ),
                  ),
                  if (productTypes.length > 1) ...[
                    const SizedBox(height: NikkooSpacing.md),
                    Wrap(
                      spacing: NikkooSpacing.xs,
                      runSpacing: NikkooSpacing.xs,
                      children: [
                        ChoiceChip(
                          label: const Text('All Types'),
                          selected: _selectedProductType == null,
                          selectedColor: detail.accentColor,
                          backgroundColor: NikkooColors.softCream,
                          side: const BorderSide(color: NikkooColors.border),
                          onSelected: (_) =>
                              setState(() => _selectedProductType = null),
                        ),
                        for (final type in productTypes)
                          ChoiceChip(
                            label: Text(type),
                            selected: _selectedProductType == type,
                            selectedColor: detail.accentColor,
                            backgroundColor: NikkooColors.softCream,
                            side: const BorderSide(color: NikkooColors.border),
                            onSelected: (_) =>
                                setState(() => _selectedProductType = type),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: NikkooSpacing.lg),
                  NikkooResponsiveGrid(
                    children: [
                      for (final product in filtered)
                        NikkooProductCard.fromCatalogProduct(
                          product,
                          accentColor: detail.accentColor,
                          onTap: () => context.go(
                            AppRoutes.productDetailPath(product.slug),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),

        // 3. Product Introduction
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.lg,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.xl),
              child: NikkooSectionHeading(
                eyebrow: 'Introduction',
                eyebrowColor: detail.accentColor,
                title: 'About ${detail.categoryLabel}',
                subtitle: detail.introduction,
              ),
            ),
          ),
        ),

        // 3. Types and Variations
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NikkooSectionHeading(
                eyebrow: 'Styles',
                eyebrowColor: NikkooColors.lavender,
                title: 'Types & Variations',
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                maxColumns: 2,
                children: [
                  for (final variation in detail.variations)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(NikkooSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SampleContentBadge(
                              label: 'Style Option',
                              backgroundColor: variation.badgeColor,
                            ),
                            const SizedBox(height: NikkooSpacing.sm),
                            Text(variation.name, style: textTheme.titleLarge),
                            const SizedBox(height: NikkooSpacing.xs),
                            Text(variation.summary, style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 4. Features & Benefits + 5. Fabric/Material Info
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          backgroundColor: NikkooColors.softCream,
          child: NikkooResponsiveGrid(
            maxColumns: 2,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NikkooSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NikkooSectionHeading(
                        eyebrow: 'Highlights',
                        eyebrowColor: NikkooColors.sageGreen,
                        title: 'Features & Benefits',
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      for (final item in detail.featuresAndBenefits)
                        Padding(
                          padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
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
                                child: Text(item, style: textTheme.bodyMedium),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NikkooSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NikkooSectionHeading(
                        eyebrow: 'Materials',
                        eyebrowColor: NikkooColors.butterYellow,
                        title: 'Fabric & Material Guide',
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      Text(
                        detail.fabricMaterialInfo,
                        style: textTheme.bodyLarge?.copyWith(
                          color: NikkooColors.charcoalMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // 6. Available Colours & Finishes + 7. Suitable Rooms
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NikkooSectionHeading(
                eyebrow: 'Palette',
                eyebrowColor: detail.accentColor,
                title: 'Sample Colours & Finishes',
                subtitle: 'Full swatch books are brought to your home during your consultation.',
              ),
              const SizedBox(height: NikkooSpacing.lg),
              Wrap(
                spacing: NikkooSpacing.md,
                runSpacing: NikkooSpacing.md,
                children: [
                  for (final finish in detail.availableFinishes)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NikkooSpacing.md,
                        vertical: NikkooSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: NikkooColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(NikkooRadii.md),
                        border: Border.all(color: NikkooColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: finish.color,
                              shape: BoxShape.circle,
                              border: Border.all(color: NikkooColors.border),
                            ),
                          ),
                          const SizedBox(width: NikkooSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(finish.name, style: textTheme.labelLarge),
                              if (finish.finishNote != null)
                                Text(finish.finishNote!, style: textTheme.bodySmall),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: NikkooSpacing.xxl),
              const NikkooSectionHeading(
                eyebrow: 'Spaces',
                eyebrowColor: NikkooColors.softSkyBlue,
                title: 'Suitable Rooms',
              ),
              const SizedBox(height: NikkooSpacing.md),
              Wrap(
                spacing: NikkooSpacing.sm,
                runSpacing: NikkooSpacing.sm,
                children: [
                  for (final room in detail.suitableRooms)
                    Chip(
                      backgroundColor: NikkooColors.softCream,
                      side: const BorderSide(color: NikkooColors.border),
                      label: Text(room, style: textTheme.labelLarge),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 8. Maintenance Instructions
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.lg,
          child: Card(
            color: NikkooColors.softCream,
            child: Padding(
              padding: const EdgeInsets.all(NikkooSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const NikkooSectionHeading(
                    eyebrow: 'Care Guide',
                    eyebrowColor: NikkooColors.lightPeach,
                    title: 'Maintenance Instructions',
                  ),
                  const SizedBox(height: NikkooSpacing.md),
                  for (var i = 0; i < detail.maintenanceInstructions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '0${i + 1}.',
                            style: textTheme.labelLarge?.copyWith(
                              color: NikkooColors.charcoal,
                            ),
                          ),
                          const SizedBox(width: NikkooSpacing.sm),
                          Expanded(
                            child: Text(
                              detail.maintenanceInstructions[i],
                              style: textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // 9. Inspiration Photographs
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'Visual Inspiration',
                eyebrowColor: NikkooColors.pastelPink,
                title: 'Sample Room Photographs',
                trailing: SampleContentBadge(label: 'Sample Gallery'),
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                children: [
                  for (final photo in detail.inspirationImages)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 4 / 3,
                            child: Image.asset(
                              photo.assetPath,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(NikkooSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SampleContentBadge(
                                  label: photo.roomTag,
                                  backgroundColor: detail.accentColor,
                                ),
                                const SizedBox(height: NikkooSpacing.xs),
                                Text(photo.caption, style: textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 10. Appointment CTA
        NikkooAppointmentBanner(
          title: 'Want to see ${detail.categoryLabel.toLowerCase()} samples in your home?',
          backgroundColor: detail.accentColor,
        ),
      ],
    );
  }
}
