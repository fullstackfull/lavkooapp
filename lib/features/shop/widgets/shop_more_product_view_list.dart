import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:provider/provider.dart';

class ShopMoreProductViewList extends StatefulWidget {
  final ScrollController scrollController;
  final int sellerId;
  final String? heroTagSuffix;
  const ShopMoreProductViewList(
      {super.key, required this.scrollController, required this.sellerId, this.heroTagSuffix});

  @override
  State<ShopMoreProductViewList> createState() =>
      _ShopMoreProductViewListState();
}

class _ShopMoreProductViewListState extends State<ShopMoreProductViewList> {
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SellerProductController>();
    final more = controller.sellerMoreProduct;
    if (more == null) {
      return const SliverToBoxAdapter(
          child: LavkooSkeleton(count: 2, height: 160));
    }
    final products = more.products ?? const [];
    if (products.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return LavkooPager(
      controller: widget.scrollController,
      onPaginate: (offset) async => await controller.getSellerProductList(
          widget.sellerId.toString(), offset, "",
          reload: false),
      totalSize: more.totalSize,
      offset: more.offset,
      sliver: LavkooProducts(
        products: products,
        card: (product) => ProductWidget(
            productModel: product,
            productNameLine: 2,
            heroTag:
                'product-image-${product.id}-shop-more-${widget.heroTagSuffix ?? ''}'),
      ),
    );
  }
}
