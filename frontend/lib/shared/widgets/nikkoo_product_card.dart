import 'package:flutter/material.dart';
import '../../core/constants/nikkoo_spacing.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../../core/widgets/nikkoo_motion.dart';
import '../../core/widgets/nikkoo_responsive_image.dart';
import '../models/catalog_models.dart';

/// Reusable pastel-accented product showcase card using optimised [NikkooResponsiveImage].
class NikkooProductCard extends StatelessWidget {
  const NikkooProductCard({
    super.key,
    required this.title,
    required this.category,
    required this.description,
    this.imageAsset,
    this.priceHint,
    this.subtitleMeta,
    this.accentColor = NikkooColors.softSkyBlue,
    this.swatches = const <Color>[],
    this.onTap,
    this.icon = Icons.curtains_outlined,
  });

  factory NikkooProductCard.fromCatalogProduct(
    CatalogProduct product, {
    Key? key,
    Color accentColor = NikkooColors.softCream,
    VoidCallback? onTap,
  }) {
    return NikkooProductCard(
      key: key,
      title: product.name,
      category: '${product.categoryName} • ${product.productType}',
      description: product.description,
      imageAsset: product.primaryImage?.url,
      subtitleMeta: '${product.material} • ${product.finish}',
      priceHint: 'View Details →',
      accentColor: accentColor,
      swatches: <Color>[product.resolvedColour],
      onTap: onTap,
    );
  }

  final String title;
  final String category;
  final String description;
  final String? imageAsset;
  final String? priceHint;
  final String? subtitleMeta;
  final Color accentColor;
  final List<Color> swatches;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return NikkooHoverLift(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 210,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: accentColor),
                    if (imageAsset != null && imageAsset!.isNotEmpty)
                      NikkooResponsiveImage(
                        source: imageAsset!,
                        altText: title,
                        placeholderColor: accentColor,
                        fallbackIcon: icon,
                      )
                    else
                      Center(
                        child: Icon(
                          icon,
                          size: 56,
                          color: NikkooColors.charcoal.withValues(alpha: 0.72),
                        ),
                      ),
                    Positioned(
                      top: NikkooSpacing.md,
                      left: NikkooSpacing.md,
                      right: NikkooSpacing.md,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: NikkooSpacing.sm,
                            vertical: NikkooSpacing.xxs + 1,
                          ),
                          decoration: BoxDecoration(
                            color: NikkooColors.warmWhite.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(NikkooRadii.pill),
                          ),
                          child: Text(
                            category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              color: NikkooColors.charcoal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(NikkooSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitleMeta != null) ...[
                      const SizedBox(height: NikkooSpacing.xxs),
                      Text(
                        subtitleMeta!,
                        style: textTheme.bodySmall?.copyWith(
                          color: NikkooColors.charcoalMuted,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: NikkooSpacing.xs),
                    Text(
                      description,
                      style: textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (swatches.isNotEmpty || priceHint != null) ...[
                      const SizedBox(height: NikkooSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (swatches.isNotEmpty)
                            Row(
                              children: [
                                for (final swatch in swatches.take(4))
                                  Container(
                                    width: 16,
                                    height: 16,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: swatch,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: NikkooColors.charcoal.withValues(alpha: 0.25),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            const SizedBox.shrink(),
                          if (priceHint != null)
                            Text(
                              priceHint!,
                              style: textTheme.labelLarge?.copyWith(
                                color: NikkooColors.charcoal,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
