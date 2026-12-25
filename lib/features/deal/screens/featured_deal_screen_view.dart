import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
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
        if (products == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 5, height: 180))
        else if (products.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(isNoInternet: false))
        else
          LavkooProducts(products: products),
      ],
    );
  }
}
