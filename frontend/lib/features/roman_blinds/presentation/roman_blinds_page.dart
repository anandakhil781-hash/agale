import 'package:flutter/material.dart';
import '../../../shared/data/nikkoo_sample_catalog.dart';
import '../../../shared/widgets/product_category_template.dart';

class RomanBlindsPage extends StatelessWidget {
  const RomanBlindsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductCategoryTemplate(
      detail: NikkooSampleCatalog.romanBlinds,
    );
  }
}
