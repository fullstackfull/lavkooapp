import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/features/deal/widgets/flash_strip.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

class FlashDealScreenView extends StatefulWidget {
  const FlashDealScreenView({super.key});
  @override
  State<FlashDealScreenView> createState() => _FlashDealScreenViewState();
}

class _FlashDealScreenViewState extends State<FlashDealScreenView> {
  @override
  Widget build(BuildContext context) {
    final deal = context.watch<FlashDealController>();

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('flash_deal', context) ?? '',
      onRefresh: () async => await context
          .read<FlashDealController>()
          .getFlashDealList(true, false),
      slivers: [
        const SliverToBoxAdapter(child: FlashStrip()),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        LavkooProductList(
          products: deal.flashDealList.isEmpty && deal.flashDeal == null
              ? null
              : deal.flashDealList,
          nothing: 'currently_no_offers_available',
          scene: LavkooScene.hourglass,
        ),
      ],
    );
  }
}
