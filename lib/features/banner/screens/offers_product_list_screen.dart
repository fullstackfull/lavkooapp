import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/widgets/hanging_offers.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

/// Everything the shop sells for less now, hung from rails: the more is taken off a thing, the lower it hangs.
class OfferProductListScreen extends StatefulWidget {
  final bool showBackButton;
  const OfferProductListScreen({super.key, this.showBackButton = true});

  @override
  State<OfferProductListScreen> createState() => _OfferProductListScreenState();
}

class _OfferProductListScreenState extends State<OfferProductListScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Provider.of<ProductController>(context, listen: false)
        .getDiscountedProductList(1, false);
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.discountedProductModel;

    return LavkooPage(
      screen: 'shop-offers',
      isNamedByItsHead: true,
      title: getTranslated('offers', context) ?? '',
      hasBack: widget.showBackButton,
      controller: scrollController,
      slivers: [
        LavkooProductList(
          products: found == null ? null : found.products ?? const [],
          nothing: 'currently_no_offers_available',
          scene: LavkooScene.megaphone,
          controller: scrollController,
          onPaginate: (offset) =>
              controller.getDiscountedProductList(offset, false),
          totalSize: found?.totalSize,
          offset: found?.offset,
          list: (products) =>
              HangingOffers(products: products, place: 'offers'),
          bones: HangingOffers.bones(),
        ),
      ],
    );
  }
}
