import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_again_from_recent_store_model.dart';
import 'package:syriapharmacy/features/shop/widgets/bought_there.dart';
import 'package:syriapharmacy/features/shop/widgets/carrier_bag.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The shops a customer bought from before: the bags they carried home stand on boards, and each of them leads back to its shop.
class ShopsAgainScreen extends StatelessWidget {
  const ShopsAgainScreen({super.key});

  static const int _onABoard = 2;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SellerProductController>();
    final bought = controller.shopAgainFromRecentStoreList;

    return LavkooPage(
      title: getTranslated('recent_store', context) ?? '',
      onRefresh: controller.getShopAgainFromRecentStore,
      slivers: [
        if (bought.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: LavkooEmpty(
                scene: LavkooScene.bagEmpty,
                title: getTranslated('no_shops_yet', context)!,
                note: getTranslated('no_shops_yet_note', context),
                action: CustomButton(
                    buttonText: getTranslated('start_shopping', context),
                    onTap: () => RouterHelper.getDashboardRoute(
                        action: RouteAction.pushNamedAndRemoveUntil,
                        page: 'home')),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.only(top: 12),
          sliver: SliverList.builder(
            itemCount: (bought.length / _onABoard).ceil(),
            itemBuilder: (context, board) {
              final here =
                  bought.skip(board * _onABoard).take(_onABoard).toList();

              return Padding(
                padding: const EdgeInsets.only(bottom: 30),
                child: LavkooShelf(
                  gutter: 26,
                  standing: [for (final one in here) _Bag(one)],
                  told: [for (final one in here) _WhatWasIn(one)],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Bag extends StatelessWidget {
  const _Bag(this.bought);

  final ShopAgainFromRecentStoreModel bought;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<SplashController>().configModel;
    final shop = bought.shopName(config);

    return LavkooPress(
      onTap: () => bought.visitAgain(config),
      outline: RoundOutline.all(8),
      label: shop,
      child: ExcludeSemantics(
        child: CarrierBag(
          shop: shop,
          mark: bought.shopMark(config),
          photo: bought.thumbnailFullUrl?.path ?? '',
        ),
      ),
    );
  }
}

/// What was bought there and what it costs today, and the word that leads back.
class _WhatWasIn extends StatelessWidget {
  const _WhatWasIn(this.bought);

  final ShopAgainFromRecentStoreModel bought;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final config = context.watch<SplashController>().configModel;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LavkooName(bought.name ?? '',
          maxLines: hasLargeLetters(context) ? 4 : 3,
          style: textBold.copyWith(
              fontSize: 14.5, height: 1.4, color: palette.text)),
      const SizedBox(height: 4),
      LavkooPrice(PriceConverter.convertPrice(context, bought.unitPrice),
          size: 19, color: palette.text),
      LavkooPress(
        onTap: () => bought.visitAgain(config),
        outline: RoundOutline.all(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: AlignmentDirectional.centerStart,
          child: Text(getTranslated('visit_again', context) ?? '',
              style: textBold.copyWith(fontSize: 14, color: palette.primary)),
        ),
      ),
    ]);
  }
}
