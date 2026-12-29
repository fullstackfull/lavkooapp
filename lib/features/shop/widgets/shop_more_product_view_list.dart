import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';

/// What else the shop of a product sells, going on as it is read.
class ShopMoreProductViewList extends StatelessWidget {
  const ShopMoreProductViewList(
      {super.key,
      required this.scrollController,
      required this.shop,
      required this.productId});

  final ScrollController scrollController;

  /// The slug of the shop.
  final String shop;

  /// The product whose page it stands on, which is not shown beside itself.
  final int productId;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SellerProductController>();
    final more = controller.sellerMoreProduct;
    if (more == null) {
      return const SliverToBoxAdapter(
          child: LavkooSkeleton(count: 2, height: 160));
    }
    final products = [
      for (final product in more.products ?? const [])
        if (product.id != productId) product,
    ];
    if (products.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return LavkooPager(
      controller: scrollController,
      onPaginate: (offset) =>
          controller.getSellerMoreProductList(shop, offset, '$productId'),
      totalSize: more.totalSize,
      offset: more.offset,
      sliver: LavkooProducts(
        products: products.cast(),
        card: (product) => ProductWidget(
            productModel: product,
            productNameLine: 2,
            heroTag: 'beside-$productId-${product.id}'),
      ),
    );
  }
}
