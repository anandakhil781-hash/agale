import 'package:flutter/material.dart';
import '../../../shared/data/nikkoo_sample_catalog.dart';
import '../../../shared/widgets/product_category_template.dart';

class CurtainsPage extends StatelessWidget {
  const CurtainsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductCategoryTemplate(
      detail: NikkooSampleCatalog.curtains,
    );
  }
}
