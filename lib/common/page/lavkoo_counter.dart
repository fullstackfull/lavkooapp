import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_small_product.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// Something to buy before a page is scrolled: a few products beside each other, on the foot of the
/// part that leads the page or right under it.
class LavkooCounter extends StatelessWidget {
  const LavkooCounter({
    super.key,
    required this.products,
    required this.place,
    required this.lead,
    this.overlap = 0,
    this.edge = 16,
  });

  /// Null while they are on their way. What is sold out is left out.
  final List<Product>? products;

  /// The name of this counter among all others, as a photograph can travel from one place only.
  final String place;

  /// The part that leads the page, told how much of its foot is stood on.
  final Widget Function(double foot) lead;

  /// How far they stand on the foot of the part that leads.
  final double overlap;
  final double edge;

  /// How wide one is, of the screen and at most: the next one is seen to follow.
  static const double _share = .72;
  static const double _widest = 280;
  static const double _gap = 10;
  static const int _most = 6;

  static bool _isToBeHad(Product product) =>
      product.productType != 'physical' || (product.currentStock ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    final shown = products?.where(_isToBeHad).take(_most).toList();
    if (shown?.isEmpty ?? false) return lead(0);

    final height = LavkooSmallProduct.heightOf(context);
    return Stack(clipBehavior: Clip.none, children: [
      Padding(
        padding: EdgeInsets.only(bottom: height - overlap),
        child: lead(overlap),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: height,
        child: _row(context, shown),
      ),
    ]);
  }

  Widget _row(BuildContext context, List<Product>? products) {
    final width = math.min(MediaQuery.sizeOf(context).width * _share, _widest);
    final row = ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: EdgeInsets.symmetric(horizontal: edge),
      itemCount: products?.length ?? 2,
      separatorBuilder: (_, __) => const SizedBox(width: _gap),
      itemBuilder: (context, index) => SizedBox(
        width: width,
        child: products == null
            ? const LavkooSmallProductBones()
            : _product(context, products[index]),
      ),
    );
    return products == null ? LavkooBones(child: row) : row;
  }

  Widget _product(BuildContext context, Product product) {
    // Prices are written again when the currency changes.
    context.watch<SplashController>();
    final photo = product.thumbnailFullUrl?.path;
    final heroTag = '$place-${product.id}';

    return LavkooSmallProduct(
      heroTag: heroTag,
      photo: photo ?? '',
      name: product.name ?? '',
      price: ProductWidget.sellingPrice(context, product),
      saving: ProductWidget.savingOf(product),
      onTap: () => RouterHelper.getProductDetailsRoute(
        action: RouteAction.push,
        productId: product.id,
        slug: product.slug,
        heroTag: heroTag,
        image: photo,
      ),
    );
  }
}
