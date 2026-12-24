import 'package:flutter/material.dart';

/// Named color/finish swatch for curtain and blind samples.
class ColorFinishOption {
  const ColorFinishOption({
    required this.name,
    required this.color,
    this.finishNote,
  });

  final String name;
  final Color color;
  final String? finishNote;
}

/// Type or variation entry within a product category.
class ProductVariation {
  const ProductVariation({
    required this.name,
    required this.summary,
    required this.badgeColor,
  });

  final String name;
  final String summary;
  final Color badgeColor;
}

/// Complete content specification for a customer-facing product category page.
class ProductCategoryDetail {
  const ProductCategoryDetail({
    required this.id,
    required this.route,
    required this.categoryLabel,
    required this.title,
    required this.heroSubtitle,
    required this.heroImageAsset,
    required this.accentColor,
    required this.introduction,
    required this.variations,
    required this.featuresAndBenefits,
    required this.fabricMaterialInfo,
    required this.availableFinishes,
    required this.suitableRooms,
    required this.maintenanceInstructions,
    required this.inspirationImages,
  });

  final String id;
  final String route;
  final String categoryLabel;
  final String title;
  final String heroSubtitle;
  final String heroImageAsset;
  final Color accentColor;
  final String introduction;
  final List<ProductVariation> variations;
  final List<String> featuresAndBenefits;
  final String fabricMaterialInfo;
  final List<ColorFinishOption> availableFinishes;
  final List<String> suitableRooms;
  final List<String> maintenanceInstructions;
  final List<InspirationImage> inspirationImages;
}

class InspirationImage {
  const InspirationImage({
    required this.assetPath,
    required this.caption,
    required this.roomTag,
  });

  final String assetPath;
  final String caption;
  final String roomTag;
}

class FeaturedDesignItem {
  const FeaturedDesignItem({
    required this.title,
    required this.category,
    required this.route,
    required this.description,
    required this.imageAsset,
    required this.accentColor,
    required this.swatches,
  });

  final String title;
  final String category;
  final String route;
  final String description;
  final String imageAsset;
  final Color accentColor;
  final List<Color> swatches;
}

/// Sample project card — always rendered with a clear "Sample Showcase" indicator.
class SampleProjectItem {
  const SampleProjectItem({
    required this.title,
    required this.category,
    required this.roomType,
    required this.summary,
    required this.imageAsset,
    required this.accentColor,
  });

  final String title;
  final String category;
  final String roomType;
  final String summary;
  final String imageAsset;
  final Color accentColor;
}

/// Sample testimonial placeholder — clearly labeled as sample preview copy.
class SampleTestimonialItem {
  const SampleTestimonialItem({
    required this.quote,
    required this.label,
    required this.contextTag,
    required this.accentColor,
  });

  final String quote;
  final String label;
  final String contextTag;
  final Color accentColor;
}

class FaqItem {
  const FaqItem({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}
