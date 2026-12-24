import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../data/initial_catalog_dataset.dart';
import '../models/catalog_models.dart';

/// Abstraction separating catalogue & gallery data access from Flutter presentation widgets.
/// Designed to serve both customer views and future admin CRUD screens.
abstract class CatalogRepository {
  Future<List<ProductCategoryModel>> listCategories();
  Future<List<CatalogProduct>> listProducts([CatalogFilter filter = const CatalogFilter()]);
  Future<CatalogProduct?> getProduct(String idOrSlug);
  Future<List<GalleryProject>> listProjects({String? category, bool includeInactive = false});

  // Admin-ready write contracts for Phase 6+ Admin Dashboard integration.
  Future<CatalogProduct> saveProduct(CatalogProduct product);
  Future<CatalogProduct?> setProductActive(String id, {required bool isActive});
}

/// Local structured repository backed by [InitialCatalogDataset] for offline/dev & test execution.
class LocalCatalogRepository implements CatalogRepository {
  LocalCatalogRepository({
    List<ProductCategoryModel>? categories,
    List<CatalogProduct>? products,
    List<GalleryProject>? projects,
  })  : _categories = List<ProductCategoryModel>.from(
          categories ?? InitialCatalogDataset.categories,
        ),
        _products = List<CatalogProduct>.from(
          products ?? InitialCatalogDataset.products,
        ),
        _projects = List<GalleryProject>.from(
          projects ?? InitialCatalogDataset.projects,
        );

  final List<ProductCategoryModel> _categories;
  final List<CatalogProduct> _products;
  final List<GalleryProject> _projects;

  @override
  Future<List<ProductCategoryModel>> listCategories() async {
    final result = _categories.where((c) => c.isActive).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }

  @override
  Future<List<CatalogProduct>> listProducts([
    CatalogFilter filter = const CatalogFilter(),
  ]) async {
    final search = filter.searchQuery?.trim().toLowerCase();

    final result = _products.where((p) {
      if (!filter.includeInactive && !p.isActive) return false;
      if (filter.category != null &&
          filter.category!.isNotEmpty &&
          p.category != filter.category) {
        return false;
      }
      if (filter.productType != null &&
          filter.productType!.isNotEmpty &&
          p.productType.toLowerCase() != filter.productType!.toLowerCase()) {
        return false;
      }
      if (search != null && search.isNotEmpty) {
        final haystack =
            '${p.name} ${p.description} ${p.material} ${p.colour} ${p.productType}'
                .toLowerCase();
        if (!haystack.contains(search)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    return result;
  }

  @override
  Future<CatalogProduct?> getProduct(String idOrSlug) async {
    for (final product in _products) {
      if (product.id == idOrSlug || product.slug == idOrSlug) {
        return product;
      }
    }
    return null;
  }

  @override
  Future<List<GalleryProject>> listProjects({
    String? category,
    bool includeInactive = false,
  }) async {
    final result = _projects.where((p) {
      if (!includeInactive && !p.isActive) return false;
      if (category != null && category.isNotEmpty && p.category != category) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    return result;
  }

  @override
  Future<CatalogProduct> saveProduct(CatalogProduct product) async {
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _products[idx] = product;
    } else {
      _products.add(product);
    }
    return product;
  }

  @override
  Future<CatalogProduct?> setProductActive(String id, {required bool isActive}) async {
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx < 0) return null;
    final updated = _products[idx].copyWith(isActive: isActive);
    _products[idx] = updated;
    return updated;
  }
}

/// REST API implementation connecting to the Express + Prisma `/api/v1/catalog` backend.
class ApiCatalogRepository implements CatalogRepository {
  const ApiCatalogRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<ProductCategoryModel>> listCategories() {
    return _apiClient.get<List<ProductCategoryModel>>(
      '/catalog/categories',
      parser: (json) {
        final list = _extractList(json);
        return list.map(ProductCategoryModel.fromJson).toList();
      },
    );
  }

  @override
  Future<List<CatalogProduct>> listProducts([
    CatalogFilter filter = const CatalogFilter(),
  ]) {
    final query = <String, dynamic>{
      if (filter.category != null && filter.category!.isNotEmpty)
        'category': filter.category,
      if (filter.productType != null && filter.productType!.isNotEmpty)
        'productType': filter.productType,
      if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty)
        'search': filter.searchQuery!.trim(),
      if (filter.includeInactive) 'includeInactive': 'true',
    };

    return _apiClient.get<List<CatalogProduct>>(
      '/catalog/products',
      queryParameters: query,
      parser: (json) {
        final list = _extractList(json);
        return list.map(CatalogProduct.fromJson).toList();
      },
    );
  }

  @override
  Future<CatalogProduct?> getProduct(String idOrSlug) {
    return _apiClient.get<CatalogProduct?>(
      '/catalog/products/$idOrSlug',
      parser: (json) {
        if (json is Map<String, dynamic> && json['data'] is Map<String, dynamic>) {
          return CatalogProduct.fromJson(json['data'] as Map<String, dynamic>);
        }
        return null;
      },
    );
  }

  @override
  Future<List<GalleryProject>> listProjects({
    String? category,
    bool includeInactive = false,
  }) {
    final query = <String, dynamic>{
      if (category != null && category.isNotEmpty) 'category': category,
      if (includeInactive) 'includeInactive': 'true',
    };

    return _apiClient.get<List<GalleryProject>>(
      '/catalog/projects',
      queryParameters: query,
      parser: (json) {
        final list = _extractList(json);
        return list.map(GalleryProject.fromJson).toList();
      },
    );
  }

  @override
  Future<CatalogProduct> saveProduct(CatalogProduct product) {
    return _apiClient.post<CatalogProduct>(
      '/admin/catalog/products',
      data: product.toJson(),
      parser: (json) {
        if (json is Map<String, dynamic> && json['data'] is Map<String, dynamic>) {
          return CatalogProduct.fromJson(json['data'] as Map<String, dynamic>);
        }
        return product;
      },
    );
  }

  @override
  Future<CatalogProduct?> setProductActive(String id, {required bool isActive}) {
    return _apiClient.post<CatalogProduct?>(
      '/admin/catalog/products/$id/status',
      data: <String, dynamic>{'isActive': isActive},
      parser: (json) {
        if (json is Map<String, dynamic> && json['data'] is Map<String, dynamic>) {
          return CatalogProduct.fromJson(json['data'] as Map<String, dynamic>);
        }
        return null;
      },
    );
  }

  static List<Map<String, dynamic>> _extractList(dynamic json) {
    if (json is Map<String, dynamic> && json['data'] is List<dynamic>) {
      return (json['data'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
    }
    return const <Map<String, dynamic>>[];
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useRemoteCatalog) {
    return ApiCatalogRepository(ref.watch(apiClientProvider));
  }
  return LocalCatalogRepository();
});

final catalogCategoriesProvider =
    FutureProvider<List<ProductCategoryModel>>((ref) {
  return ref.watch(catalogRepositoryProvider).listCategories();
});

final catalogProductsProvider =
    FutureProvider.family<List<CatalogProduct>, CatalogFilter>((ref, filter) {
  return ref.watch(catalogRepositoryProvider).listProducts(filter);
});

final catalogProductDetailProvider =
    FutureProvider.family<CatalogProduct?, String>((ref, idOrSlug) {
  return ref.watch(catalogRepositoryProvider).getProduct(idOrSlug);
});

final galleryProjectsProvider =
    FutureProvider.family<List<GalleryProject>, String?>((ref, category) {
  return ref.watch(catalogRepositoryProvider).listProjects(category: category);
});
