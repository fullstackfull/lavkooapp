import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class ViewAllProductScreen extends StatefulWidget {
  final ProductType productType;
  const ViewAllProductScreen({super.key, required this.productType});

  @override
  State<ViewAllProductScreen> createState() => _ViewAllProductScreenState();
}

class _ViewAllProductScreenState extends State<ViewAllProductScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    Provider.of<ProductController>(context, listen: false)
        .getAllProductModelByType(
      offset: 1,
      type: widget.productType,
      isUpdate: false,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.allProductModel;

    return LavkooPage(
      screen: 'shop-products',
      title: getTranslated(_getTitle(widget.productType), context) ?? '',
      controller: _scrollController,
      slivers: [
        if (found?.products == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 5, height: 180))
        else if (found!.products!.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(isNoInternet: false))
        else
          LavkooPager(
            controller: _scrollController,
            onPaginate: (offset) => controller.getAllProductModelByType(
                offset: offset, type: widget.productType),
            totalSize: found.totalSize,
            offset: found.offset,
            sliver: LavkooProducts(products: found.products!),
          ),
      ],
    );
  }

  String _getTitle(ProductType productType) => switch (productType) {
        ProductType.featuredProduct => 'featured_product',
        ProductType.justForYou => 'just_for_you',
        ProductType.bestSelling => 'best_selling',
        ProductType.topProduct => 'top_product',
        ProductType.newArrival => 'new_arrival',
        ProductType.discountedProduct => 'discounted_product',
        ProductType.latestProduct => 'latest_product',
        ProductType.allProduct || ProductType.sellerProduct => 'all_products',
      };
}
