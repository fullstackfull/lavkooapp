import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/tagged_shelf.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/widgets/ranked_products.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_coupon_item_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What a shop puts forward: its coupons, its aisles, what it clears, what sells best in it, and the products it chose itself. It is one part
/// of the shop's page, and scrolls with it.
class ShopOverviewScreen extends StatelessWidget {
  final String slug;
  final ScrollController scrollController;
  final SellerNavigationModel? sellerNavigationModel;

  /// The ways into its departments. They lead to the list of the shop's products, so there are none where the overview is opened by itself.
  final Widget? aisles;

  const ShopOverviewScreen(
      {super.key,
      required this.slug,
      required this.scrollController,
      this.aisles,
      this.sellerNavigationModel});

  static const String _place = 'overview-of-a-shop';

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
    final best = chosen.productModel?.products ?? const <Product>[];

    return SliverMainAxisGroup(slivers: [
      if (coupons.isNotEmpty)
        SliverToBoxAdapter(child: _Coupons(coupons: coupons)),
      if (aisles case final aisles?) SliverToBoxAdapter(child: aisles),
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
        SliverToBoxAdapter(
          child: TaggedShelf(
              products: cleared, place: _place, seller: sellerNavigationModel),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 26)),
      ],
      if (best.isNotEmpty) ...[
        SliverToBoxAdapter(
            child: LavkooHeading(getTranslated('best_selling', context)!)),
        SliverToBoxAdapter(
          child: RankedProducts(
              products: best, place: _place, seller: sellerNavigationModel),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 26)),
      ],
      ..._chosen(context, chosen),
    ]);
  }

  /// What the shop put forward itself or, where it chose nothing, what is recommended of it.
  List<Widget> _chosen(BuildContext context, SellerProductController chosen) {
    final featured = chosen.sellerWiseFeaturedProduct;
    final hasNone = featured != null && (featured.products?.isEmpty ?? true);
    final shown = hasNone ? chosen.sellerWiseRecommendedProduct : featured;
    if (shown == null) {
      return const [
        SliverToBoxAdapter(child: LavkooIfReached(child: ProductShimmer()))
      ];
    }
    if (shown.products?.isEmpty ?? true) return const [];

    return [
      SliverToBoxAdapter(
        child: LavkooHeading(getTranslated(
            hasNone ? 'recommanded_products' : 'featured_products', context)!),
      ),
      LavkooPager(
        key: ValueKey(hasNone),
        controller: scrollController,
        totalSize: shown.totalSize,
        offset: shown.offset,
        limit: shown.limit,
        onPaginate: (offset) => hasNone
            ? chosen.getSellerWiseRecommendedProductList(slug, offset)
            : chosen.getSellerWiseFeaturedProductList(slug, offset),
        sliver: LavkooProducts(products: shown.products!, card: _card),
      ),
    ];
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
