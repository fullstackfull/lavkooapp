import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

class FeaturedDealScreenView extends StatelessWidget {
  const FeaturedDealScreenView({super.key});
  @override
  Widget build(BuildContext context) {
    final products =
        context.watch<FeaturedDealController>().featuredDealProductList;

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('featured_deals', context) ?? '',
      onRefresh: () async =>
          await context.read<FeaturedDealController>().getFeaturedDealList(),
      slivers: [
        LavkooProductList(
          products: products,
          nothing: 'currently_no_offers_available',
          scene: LavkooScene.megaphone,
        ),
      ],
    );
  }
}
