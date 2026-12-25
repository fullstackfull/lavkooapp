import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_item_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';

class ProductShimmer extends StatelessWidget {
  final bool isEnabled;
  final bool isHomePage;
  const ProductShimmer(
      {super.key, required this.isEnabled, required this.isHomePage});

  @override
  Widget build(BuildContext context) {
    final columns = LavkooProducts.columnsOf(context);

    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: .58),
        itemCount: columns * 3,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) => const ProductShimmerItemWidget(),
      ),
    );
  }
}
