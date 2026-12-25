import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_category_rail.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_coupon_item_widget.dart';
import 'package:provider/provider.dart';

/// What a shop puts forward: its coupons, its aisles, what it clears, and the products it chose itself. It is one part of the shop's page, and
/// scrolls with it.
class ShopOverviewScreen extends StatelessWidget {
  final String slug;
  final ScrollController scrollController;
  final SellerNavigationModel? sellerNavigationModel;

  /// Move the store page to its products tab — the aisles narrow the listing,
  /// the page owns which tab is showing. Null where this screen is opened on
  /// its own, without a products tab to send anyone to: the category rail has
  /// no destination there, so it is not drawn.
  final VoidCallback? onBrowseProducts;

  const ShopOverviewScreen(
      {super.key,
      required this.slug,
      required this.scrollController,
      this.onBrowseProducts,
      this.sellerNavigationModel});

  Widget _card(Product product) => ProductWidget(
      productModel: product,
      productNameLine: 2,
      sellerNavigationModel: sellerNavigationModel);

  @override
  Widget build(BuildContext context) {
    final coupons =
        context.watch<CouponController>().couponItemModel?.coupons ?? const [];
    final cleared =
        context.watch<ShopController>().clearanceProductModel?.products ??
            const <Product>[];
    final chosen = context.watch<SellerProductController>();
    final featured = chosen.sellerWiseFeaturedProduct;
    final recommended = chosen.sellerWiseRecommendedProduct;

    return SliverMainAxisGroup(slivers: [
      if (coupons.isNotEmpty)
        SliverToBoxAdapter(child: _Coupons(coupons: coupons)),
      if (onBrowseProducts case final onBrowse?)
        SliverToBoxAdapter(
            child: ShopCategoryRail(slug: slug, onBrowse: onBrowse)),
      if (cleared.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: LavkooHeading(
            getTranslated('clearance_sale_banner', context)!,
            trailing: LavkooAll(
                onTap: () =>
                    RouterHelper.getClearanceSaleShopProductScreenRoute(
                        slug: slug)),
          ),
        ),
        SliverToBoxAdapter(child: LavkooRail(products: cleared, card: _card)),
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
      ],
      if (featured == null)
        const SliverToBoxAdapter(
            child: ProductShimmer(isEnabled: true, isHomePage: false))
      else if (featured.products?.isNotEmpty ?? false) ...[
        SliverToBoxAdapter(
            child: LavkooHeading(getTranslated('featured_products', context)!)),
        LavkooPager(
          key: const ValueKey('featured'),
          controller: scrollController,
          totalSize: featured.totalSize,
          offset: featured.offset,
          limit: featured.limit,
          onPaginate: (offset) =>
              chosen.getSellerWiseFeaturedProductList(slug, offset),
          sliver: LavkooProducts(products: featured.products!, card: _card),
        ),
      ] else if (recommended == null)
        const SliverToBoxAdapter(
            child: ProductShimmer(isEnabled: true, isHomePage: false))
      else if (recommended.products?.isNotEmpty ?? false) ...[
        SliverToBoxAdapter(
            child:
                LavkooHeading(getTranslated('recommanded_products', context)!)),
        LavkooPager(
          key: const ValueKey('recommended'),
          controller: scrollController,
          totalSize: recommended.totalSize,
          offset: recommended.offset,
          limit: recommended.limit,
          onPaginate: (offset) =>
              chosen.getSellerWiseRecommendedProductList(slug, offset),
          sliver: LavkooProducts(products: recommended.products!, card: _card),
        ),
      ],
    ]);
  }
}

/// The coupons of the shop, one beside the other, as wide as the page when there is only one.
class _Coupons extends StatelessWidget {
  const _Coupons({required this.coupons});

  final List<Coupons> coupons;

  @override
  Widget build(BuildContext context) {
    if (coupons.length == 1) {
      return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: ShopCouponItem(coupons: coupons.first));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final coupon in coupons)
          Container(
              width: MediaQuery.sizeOf(context).width * .82,
              margin: const EdgeInsetsDirectional.only(end: 12),
              child: ShopCouponItem(coupons: coupon)),
      ]),
    );
  }
}
