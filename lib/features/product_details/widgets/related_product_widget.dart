import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:provider/provider.dart';

class RelatedProductWidget extends StatelessWidget {
  const RelatedProductWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Consumer<ProductController>(
      builder: (context, prodProvider, child) {
        return Column(children: [
          prodProvider.relatedProductList != null
              ? prodProvider.relatedProductList!.isNotEmpty
                  ? _rail(context, look, prodProvider.relatedProductList!)

                  // RepaintBoundary(
                  //   child: MasonryGridView.count(
                  //     crossAxisCount: ResponsiveHelper.isTab(context)? 3 : 2,
                  //     itemCount: prodProvider.relatedProductList!.length,
                  //     shrinkWrap: true,
                  //     physics: const NeverScrollableScrollPhysics(),
                  //     itemBuilder: (BuildContext context, int index) => ProductWidget(productModel: prodProvider.relatedProductList![index]),
                  //   ),
                  // )

                  : const SizedBox()
              : ProductShimmer(
                  isHomePage: false,
                  isEnabled: Provider.of<ProductController>(context)
                          .relatedProductList ==
                      null),
        ]);
      },
    );
  }

  Widget _rail(BuildContext context, LavkooLook look, List<Product> products) {
    const width = 172.0;

    return SizedBox(
      height: LavkooProductCard.heightOf(context, look, width - 10) + 10,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding:
            const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
        itemCount: products.length,
        itemBuilder: (_, index) => SizedBox(
            width: width, child: ProductWidget(productModel: products[index])),
      ),
    );
  }
}
