import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Products of the same kind as the one the page is about.
class RelatedProductWidget extends StatelessWidget {
  const RelatedProductWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductController>().relatedProductList;
    if (products != null && products.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooHeading(getTranslated('related_products', context)!),
        products == null
            ? const LavkooSkeleton(count: 1, height: 220)
            : LavkooRail(products: products),
      ]),
    );
  }
}
