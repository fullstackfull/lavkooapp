import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The products a page is about, from its first moment: bones as high as their cards while they are
/// on their way, what is so and a way on where there are none, and their next part as the reader
/// comes near the end of the ones that are there.
class LavkooProductList extends StatelessWidget {
  const LavkooProductList({
    super.key,
    required this.products,
    this.nothing = 'no_product_found',
    this.scene = LavkooScene.shelf,
    this.controller,
    this.onPaginate,
    this.totalSize,
    this.offset,
    this.list,
    this.bones,
  });

  /// Null while they are on their way.
  final List<Product>? products;

  /// The key of the words, and the object, for a page that has none.
  final String nothing;
  final LavkooScene scene;

  /// What scrolls the page, for a list that comes in parts.
  final ScrollController? controller;
  final Function(int offset)? onPaginate;
  final int? totalSize;
  final int? offset;

  /// The sliver a page draws its products in, and what stands in its place while they are on their way. The cards of the shop, two and two,
  /// where nothing is said.
  final Widget Function(List<Product> products)? list;
  final Widget? bones;

  @override
  Widget build(BuildContext context) {
    final products = this.products;
    if (products == null) {
      return SliverToBoxAdapter(
          child: LavkooIfReached(child: bones ?? const ProductShimmer()));
    }
    if (products.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: NoInternetOrDataScreenWidget(
          isNoInternet: false,
          message: nothing,
          scene: scene,
          action: CustomButton(
            buttonText: getTranslated('browse_categories', context),
            onTap: RouterHelper.getCategoryScreenRoute,
          ),
        ),
      );
    }
    final list =
        this.list?.call(products) ?? LavkooProducts(products: products);
    final onPaginate = this.onPaginate;
    if (controller == null || onPaginate == null) return list;

    return LavkooPager(
      controller: controller!,
      onPaginate: onPaginate,
      totalSize: totalSize,
      offset: offset,
      sliver: list,
    );
  }
}
