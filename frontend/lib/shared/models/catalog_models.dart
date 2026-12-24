import 'package:flutter/material.dart';

/// Media descriptor supporting both bundled assets and remote CDN/S3 URLs.
class CatalogImage {
  const CatalogImage({
    required this.url,
    required this.altText,
    this.sortOrder = 0,
  });

  factory CatalogImage.fromJson(Map<String, dynamic> json) {
    return CatalogImage(
      url: json['url'] as String? ?? '',
      altText: json['altText'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  final String url;
  final String altText;
  final int sortOrder;

  bool get isNetwork =>
      url.startsWith('http://') || url.startsWith('https://');

  Map<String, dynamic> toJson() => <String, dynamic>{
        'url': url,
        'altText': altText,
        'sortOrder': sortOrder,
      };
}

/// Top-level product category entity manageable from the admin catalogue.
class ProductCategoryModel {
  const ProductCategoryModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) {
    return ProductCategoryModel(
      id: json['id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  final String id;
  final String slug;
  final String name;
  final String description;
  final int sortOrder;
  final bool isActive;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'slug': slug,
        'name': name,
        'description': description,
        'sortOrder': sortOrder,
        'isActive': isActive,
      };
}

/// Structured product model aligned with backend PostgreSQL/Prisma and future Admin CRUD.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.slug,
    required this.category,
    required this.categoryName,
    required this.name,
    required this.description,
    required this.productType,
    required this.material,
    required this.colour,
    this.colourHex,
    required this.finish,
    required this.features,
    required this.maintenanceInstructions,
    required this.images,
    this.displayOrder = 0,
    this.isActive = true,
  });

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'] as List<dynamic>? ?? const <dynamic>[];
    final images = rawImages
        .whereType<Map<String, dynamic>>()
        .map(CatalogImage.fromJson)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return CatalogProduct(
      id: json['id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryName: json['categoryName'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      productType: json['productType'] as String? ?? '',
      material: json['material'] as String? ?? '',
      colour: json['colour'] as String? ?? '',
      colourHex: json['colourHex'] as String?,
      finish: json['finish'] as String? ?? '',
      features: (json['features'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      maintenanceInstructions:
          (json['maintenanceInstructions'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(),
      images: images,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  final String id;
  final String slug;
  final String category;
  final String categoryName;
  final String name;
  final String description;
  final String productType;
  final String material;
  final String colour;
  final String? colourHex;
  final String finish;
  final List<String> features;
  final List<String> maintenanceInstructions;
  final List<CatalogImage> images;
  final int displayOrder;
  final bool isActive;

  CatalogImage? get primaryImage => images.isNotEmpty ? images.first : null;

  Color get resolvedColour {
    final hex = colourHex;
    if (hex == null || !hex.startsWith('#') || hex.length != 7) {
      return const Color(0xFFF9F4EC);
    }
    final parsed = int.tryParse(hex.substring(1), radix: 16);
    if (parsed == null) return const Color(0xFFF9F4EC);
    return Color(0xFF000000 | parsed);
  }

  CatalogProduct copyWith({
    String? id,
    String? slug,
    String? category,
    String? categoryName,
    String? name,
    String? description,
    String? productType,
    String? material,
    String? colour,
    String? colourHex,
    String? finish,
    List<String>? features,
    List<String>? maintenanceInstructions,
    List<CatalogImage>? images,
    int? displayOrder,
    bool? isActive,
  }) {
    return CatalogProduct(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      category: category ?? this.category,
      categoryName: categoryName ?? this.categoryName,
      name: name ?? this.name,
      description: description ?? this.description,
      productType: productType ?? this.productType,
      material: material ?? this.material,
      colour: colour ?? this.colour,
      colourHex: colourHex ?? this.colourHex,
      finish: finish ?? this.finish,
      features: features ?? this.features,
      maintenanceInstructions: maintenanceInstructions ?? this.maintenanceInstructions,
      images: images ?? this.images,
      displayOrder: displayOrder ?? this.displayOrder,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'slug': slug,
        'category': category,
        'categoryName': categoryName,
        'name': name,
        'description': description,
        'productType': productType,
        'material': material,
        'colour': colour,
        'colourHex': colourHex,
        'finish': finish,
        'features': features,
        'maintenanceInstructions': maintenanceInstructions,
        'images': images.map((e) => e.toJson()).toList(),
        'displayOrder': displayOrder,
        'isActive': isActive,
      };
}

/// Structured gallery/project item supporting before/after photos and multiple project images.
class GalleryProject {
  const GalleryProject({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.category,
    required this.roomType,
    required this.fabricDetails,
    required this.colourDetails,
    required this.beforePhotos,
    required this.afterPhotos,
    required this.galleryImages,
    this.displayOrder = 0,
    this.isSample = true,
    this.isActive = true,
  });

  factory GalleryProject.fromJson(Map<String, dynamic> json) {
    List<CatalogImage> parseImages(String key) {
      final raw = json[key] as List<dynamic>? ?? const <dynamic>[];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CatalogImage.fromJson)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    return GalleryProject(
      id: json['id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      roomType: json['roomType'] as String? ?? '',
      fabricDetails: json['fabricDetails'] as String? ?? '',
      colourDetails: json['colourDetails'] as String? ?? '',
      beforePhotos: parseImages('beforePhotos'),
      afterPhotos: parseImages('afterPhotos'),
      galleryImages: parseImages('galleryImages'),
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      isSample: json['isSample'] as bool? ?? true,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  final String id;
  final String slug;
  final String title;
  final String description;
  final String category;
  final String roomType;
  final String fabricDetails;
  final String colourDetails;
  final List<CatalogImage> beforePhotos;
  final List<CatalogImage> afterPhotos;
  final List<CatalogImage> galleryImages;
  final int displayOrder;
  final bool isSample;
  final bool isActive;

  CatalogImage? get coverImage {
    if (galleryImages.isNotEmpty) return galleryImages.first;
    if (afterPhotos.isNotEmpty) return afterPhotos.first;
    if (beforePhotos.isNotEmpty) return beforePhotos.first;
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'slug': slug,
        'title': title,
        'description': description,
        'category': category,
        'roomType': roomType,
        'fabricDetails': fabricDetails,
        'colourDetails': colourDetails,
        'beforePhotos': beforePhotos.map((e) => e.toJson()).toList(),
        'afterPhotos': afterPhotos.map((e) => e.toJson()).toList(),
        'galleryImages': galleryImages.map((e) => e.toJson()).toList(),
        'displayOrder': displayOrder,
        'isSample': isSample,
        'isActive': isActive,
      };
}

/// Filter value object used by Riverpod family providers.
@immutable
class CatalogFilter {
  const CatalogFilter({
    this.category,
    this.productType,
    this.searchQuery,
    this.includeInactive = false,
  });

  final String? category;
  final String? productType;
  final String? searchQuery;
  final bool includeInactive;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CatalogFilter &&
            other.category == category &&
            other.productType == productType &&
            other.searchQuery == searchQuery &&
            other.includeInactive == includeInactive);
  }

  @override
  int get hashCode =>
      Object.hash(category, productType, searchQuery, includeInactive);
}
