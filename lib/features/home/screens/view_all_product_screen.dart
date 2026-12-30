import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/product/widgets/hanging_offers.dart';
import 'package:syriapharmacy/features/product/widgets/picture_wall.dart';
import 'package:syriapharmacy/features/product/widgets/product_ranking.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

/// All products of one kind, each kind in the shape that tells what it is: what sells best by the number of its place, what is reduced
/// hanging from rails, and everything else as pictures on a wall.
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
    HowFresh.isBack.addListener(_askAgain);
  }

  void _askAgain() =>
      context.read<ProductController>().askForAllAgain(widget.productType);

  @override
  void dispose() {
    HowFresh.isBack.removeListener(_askAgain);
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
        LavkooProductList(
          products: found?.products,
          controller: _scrollController,
          onPaginate: (offset) => controller.getAllProductModelByType(
              offset: offset, type: widget.productType),
          totalSize: found?.totalSize,
          offset: found?.offset,
          list: _list,
          bones: _bones,
        ),
      ],
    );
  }

  String get _place => 'all-${widget.productType.name}';

  Widget _list(List<Product> products) => switch (widget.productType) {
        ProductType.bestSelling =>
          ProductRanking(products: products, place: _place),
        ProductType.discountedProduct =>
          HangingOffers(products: products, place: _place),
        _ => PictureWall(products: products, place: _place),
      };

  Widget get _bones => switch (widget.productType) {
        ProductType.bestSelling =>
          const LavkooSkeleton(count: 6, height: 132, hasPicture: true),
        ProductType.discountedProduct => HangingOffers.bones(),
        _ => PictureWall.bones(),
      };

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
