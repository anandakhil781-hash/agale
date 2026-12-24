import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_loading_state.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_responsive_image.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/models/catalog_models.dart';
import '../../../shared/services/catalog_repository.dart';
import '../../../shared/services/external_link_service.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';
import '../../../shared/widgets/nikkoo_product_card.dart';
import '../../../shared/widgets/sample_badge.dart';

/// Product detail screen displaying multi-image gallery, specs, care instructions, and appointment CTA.
class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.idOrSlug,
  });

  final String idOrSlug;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  int _selectedImageIndex = 0;

  @override
  void didUpdateWidget(covariant ProductDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.idOrSlug != widget.idOrSlug) {
      _selectedImageIndex = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(catalogProductDetailProvider(widget.idOrSlug));

    return productAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: NikkooSpacing.xxl),
        child: NikkooLoadingState(message: 'Loading product details...'),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(NikkooSpacing.xl),
        child: NikkooErrorState(
          message: err.toString(),
          onRetry: () => ref.invalidate(catalogProductDetailProvider(widget.idOrSlug)),
        ),
      ),
      data: (product) {
        if (product == null) {
          return Padding(
            padding: const EdgeInsets.all(NikkooSpacing.xl),
            child: NikkooErrorState(
              title: 'Product not found',
              message: 'We could not find the requested curtain or blind item.',
              retryLabel: 'Browse Catalogue',
              onRetry: () => context.go(AppRoutes.catalogue),
            ),
          );
        }

        return _ProductDetailBody(
          product: product,
          selectedImageIndex: _selectedImageIndex,
          onSelectImage: (index) => setState(() => _selectedImageIndex = index),
        );
      },
    );
  }
}

class _ProductDetailBody extends ConsumerWidget {
  const _ProductDetailBody({
    required this.product,
    required this.selectedImageIndex,
    required this.onSelectImage,
  });

  final CatalogProduct product;
  final int selectedImageIndex;
  final ValueChanged<int> onSelectImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final images = product.images;
    final activeIndex =
        selectedImageIndex < images.length ? selectedImageIndex : 0;
    final activeImage = images.isNotEmpty ? images[activeIndex] : null;
    final relatedAsync = ref.watch(
      catalogProductsProvider(CatalogFilter(category: product.category)),
    );

    return Column(
      children: [
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: NikkooSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => context.go('/${product.category}'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text('Back to ${product.categoryName}'),
                    ),
                    const SampleContentBadge(label: 'Sample Product Specification'),
                  ],
                ),
                const SizedBox(height: NikkooSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 860;

                    final galleryPanel = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(NikkooRadii.lg),
                          child: AspectRatio(
                            aspectRatio: 4 / 3,
                            child: activeImage != null
                                ? NikkooResponsiveImage(
                                    source: activeImage.url,
                                    altText: activeImage.altText,
                                  )
                                : Container(
                                    color: NikkooColors.softCream,
                                    child: const Icon(Icons.curtains_rounded, size: 64),
                                  ),
                          ),
                        ),
                        if (images.length > 1) ...[
                          const SizedBox(height: NikkooSpacing.sm),
                          Wrap(
                            spacing: NikkooSpacing.sm,
                            runSpacing: NikkooSpacing.sm,
                            children: [
                              for (var i = 0; i < images.length; i++)
                                InkWell(
                                  onTap: () => onSelectImage(i),
                                  borderRadius: BorderRadius.circular(NikkooRadii.sm),
                                  child: Container(
                                    width: 88,
                                    height: 66,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(NikkooRadii.sm),
                                      border: Border.all(
                                        color: i == activeIndex
                                            ? NikkooColors.charcoal
                                            : NikkooColors.border,
                                        width: i == activeIndex ? 2 : 1,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: NikkooResponsiveImage(
                                      source: images[i].url,
                                      altText: images[i].altText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    );

                    final detailsPanel = Container(
                      padding: const EdgeInsets.all(NikkooSpacing.xl),
                      decoration: BoxDecoration(
                        color: NikkooColors.softCream,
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
                                label: product.categoryName,
                                backgroundColor: NikkooColors.pastelPink,
                              ),
                              SampleContentBadge(
                                label: product.productType,
                                backgroundColor: NikkooColors.lavender,
                              ),
                            ],
                          ),
                          const SizedBox(height: NikkooSpacing.md),
                          Text(product.name, style: textTheme.headlineLarge),
                          const SizedBox(height: NikkooSpacing.sm),
                          Text(
                            product.description,
                            style: textTheme.bodyLarge?.copyWith(
                              color: NikkooColors.charcoalMuted,
                            ),
                          ),
                          const SizedBox(height: NikkooSpacing.lg),
                          _SpecRow(label: 'Material', value: product.material),
                          _SpecRow(label: 'Finish', value: product.finish),
                          Padding(
                            padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 110,
                                  child: Text('Colour', style: textTheme.labelLarge),
                                ),
                                Container(
                                  width: 18,
                                  height: 18,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: product.resolvedColour,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: NikkooColors.border),
                                  ),
                                ),
                                Expanded(
                                  child: Text(product.colour, style: textTheme.bodyLarge),
                                ),
                              ],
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
                                          'Hello Nikkoo Curtains, I would like to see samples of ${product.name} (${product.colour}).',
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );

                    if (!isWide) {
                      return Column(
                        children: [
                          galleryPanel,
                          const SizedBox(height: NikkooSpacing.lg),
                          detailsPanel,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: galleryPanel),
                        const SizedBox(width: NikkooSpacing.lg),
                        Expanded(flex: 5, child: detailsPanel),
                      ],
                    );
                  },
                ),
                const SizedBox(height: NikkooSpacing.xl),
                NikkooResponsiveGrid(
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
                              title: 'Features',
                            ),
                            const SizedBox(height: NikkooSpacing.md),
                            for (final feature in product.features)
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
                                      child: Text(feature, style: textTheme.bodyMedium),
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
                              eyebrow: 'Care Guide',
                              eyebrowColor: NikkooColors.lightPeach,
                              title: 'Maintenance Instructions',
                            ),
                            const SizedBox(height: NikkooSpacing.md),
                            for (final care in product.maintenanceInstructions)
                              Padding(
                                padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.cleaning_services_outlined,
                                      size: 18,
                                      color: NikkooColors.charcoal,
                                    ),
                                    const SizedBox(width: NikkooSpacing.sm),
                                    Expanded(
                                      child: Text(care, style: textTheme.bodyMedium),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                relatedAsync.when(
                  data: (items) {
                    final related = items.where((p) => p.id != product.id).toList();
                    if (related.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: NikkooSpacing.xxl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NikkooSectionHeading(
                            eyebrow: 'More in ${product.categoryName}',
                            eyebrowColor: NikkooColors.butterYellow,
                            title: 'Related Designs',
                          ),
                          const SizedBox(height: NikkooSpacing.lg),
                          NikkooResponsiveGrid(
                            children: [
                              for (final item in related.take(3))
                                NikkooProductCard.fromCatalogProduct(
                                  item,
                                  onTap: () => context.go(
                                    AppRoutes.productDetailPath(item.slug),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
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

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: textTheme.labelLarge),
          ),
          Expanded(
            child: Text(value, style: textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
