import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/deal_panel.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The deal that runs now, with its clock and what it is about over the edge of its card, and under
/// it everything that is sold in it.
class FlashDealScreenView extends StatelessWidget {
  const FlashDealScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    // The controller speaks every second. The clock counts by itself, and the page is drawn anew
    // only with another answer of the shop.
    final (deal, hasAnswered, _) = context.select((FlashDealController one) =>
        (one.flashDeal, one.hasAnswered, one.flashDealList.length));
    final controller = context.read<FlashDealController>();
    final products = controller.flashDealList;
    final runs = (controller.duration ?? Duration.zero) > Duration.zero;

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('flash_deal', context) ?? '',
      onRefresh: () => controller.getFlashDealList(true, false),
      slivers: [
        if (deal != null && runs)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: DealPanel(
                title: deal.title ?? getTranslated('flash_deal', context) ?? '',
                subtitle: getTranslated(
                    'grab_the_best_offers_before_time_runs_out', context),
                endsAt: controller.endsAt,
                photos: DealPanel.photosOf(products),
              ),
            ),
          ),
        LavkooProductList(
          products: products.isEmpty && !hasAnswered ? null : products,
          nothing: 'currently_no_offers_available',
          scene: LavkooScene.hourglass,
        ),
      ],
    );
  }
}
