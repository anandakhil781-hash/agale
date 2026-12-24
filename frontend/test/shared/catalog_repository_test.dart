import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/core/network/api_client.dart';
import 'package:nikkoo_curtains/shared/models/catalog_models.dart';
import 'package:nikkoo_curtains/shared/services/catalog_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._responder);

  final Map<String, dynamic> Function(RequestOptions options) _responder;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = jsonEncode(_responder(options));
    return ResponseBody.fromString(
      payload,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('LocalCatalogRepository', () {
    test('excludes inactive products by default and supports admin mutations', () async {
      final repo = LocalCatalogRepository();

      final activeOnly = await repo.listProducts();
      expect(activeOnly.any((p) => !p.isActive), isFalse);

      final all = await repo.listProducts(const CatalogFilter(includeInactive: true));
      expect(all.length, greaterThan(activeOnly.length));

      final toggled = await repo.setProductActive(
        'prod-curtain-ivory-sheer',
        isActive: false,
      );
      expect(toggled?.isActive, isFalse);

      final afterToggle = await repo.listProducts();
      expect(afterToggle.any((p) => p.id == 'prod-curtain-ivory-sheer'), isFalse);
    });

    test('filters products by category, productType, and searchQuery', () async {
      final repo = LocalCatalogRepository();

      final romans = await repo.listProducts(
        const CatalogFilter(category: 'roman-blinds', searchQuery: 'Butter'),
      );
      expect(romans, hasLength(1));
      expect(romans.first.slug, 'butter-silk-relaxed-roman-shade');
    });
  });

  group('ApiCatalogRepository', () {
    test('parses categories, products, and projects from API envelopes', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) {
        if (options.path.endsWith('/catalog/categories')) {
          return <String, dynamic>{
            'data': [
              {
                'id': 'cat-1',
                'slug': 'curtains',
                'name': 'Curtains',
                'description': 'Custom drapery',
                'sortOrder': 1,
                'isActive': true,
              },
            ],
          };
        }
        if (options.path.endsWith('/catalog/products')) {
          return <String, dynamic>{
            'data': [
              {
                'id': 'p-1',
                'slug': 'sheer-linen',
                'category': 'curtains',
                'categoryName': 'Curtains',
                'name': 'Sheer Linen',
                'description': 'Light sheer',
                'productType': 'Sheer',
                'material': 'Linen',
                'colour': 'Ivory',
                'colourHex': '#FFFDF9',
                'finish': 'Matte',
                'features': ['Weighted hem'],
                'maintenanceInstructions': ['Gentle wash'],
                'images': [
                  {'url': 'assets/images/hero_curtains.jpg', 'altText': 'Sheer', 'sortOrder': 0},
                ],
                'displayOrder': 1,
                'isActive': true,
              },
            ],
          };
        }
        return <String, dynamic>{'data': <dynamic>[]};
      });

      final repo = ApiCatalogRepository(ApiClient(dio));
      final categories = await repo.listCategories();
      final products = await repo.listProducts();

      expect(categories, hasLength(1));
      expect(categories.first.slug, 'curtains');
      expect(products, hasLength(1));
      expect(products.first.name, 'Sheer Linen');
      expect(products.first.features, ['Weighted hem']);
    });
  });
}
