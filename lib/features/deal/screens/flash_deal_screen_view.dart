import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_night_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/deal/widgets/candle_lit_products.dart';
import 'package:syriapharmacy/features/deal/widgets/deal_candle.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The deal that runs now, in the evening, by the light of a candle that has burnt down as far as the time of the deal has gone. What is
/// sold in it stands under the candle in its light.
class FlashDealScreenView extends StatelessWidget {
  const FlashDealScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    // The controller speaks every second. The clock counts by itself, and the page is drawn anew only with another answer of the shop.
    final (deal, hasAnswered, _) = context.select((FlashDealController one) =>
        (one.flashDeal, one.hasAnswered, one.flashDealList.length));
    final controller = context.read<FlashDealController>();
    final products = controller.flashDealList;
    final title = deal?.title ?? getTranslated('flash_deal', context) ?? '';

    return LavkooNightPage(
      child: TimeLeft(
        until: controller.endsAt,
        builder: (context, left) {
          final isOver = left != null && left <= Duration.zero;
          final runs = deal != null && products.isNotEmpty && !isOver;

          return LavkooPage(
            screen: 'shop-offers',
            title: title,
            beginsWithItsName: runs,
            onRefresh: () => controller.getFlashDealList(true, false),
            slivers: [
              if (runs) ...[
                SliverToBoxAdapter(
                  child: _CandleAndClock(
                    title: title,
                    begins: DateTime.tryParse(deal.startDate ?? ''),
                    ends: controller.endsAt,
                  ),
                ),
                CandleLitProducts(products: products, place: 'flash-deal'),
              ] else if (hasAnswered || isOver)
                const _NoDeal()
              else
                SliverToBoxAdapter(
                    child: LavkooIfReached(child: CandleLitProducts.bones())),
            ],
          );
        },
      ),
    );
  }
}

/// What the deal is called and how long it still runs, and beside that the candle that gives the page its light.
class _CandleAndClock extends StatelessWidget {
  const _CandleAndClock(
      {required this.title, required this.begins, required this.ends});

  final String title;
  final DateTime? begins;

  /// Null for a deal without an end.
  final DateTime? ends;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ends = this.ends;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 26),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              header: true,
              child: LavkooHeadline(title, size: 30, color: look.palette.text),
            ),
            if (ends != null) ...[
              const SizedBox(height: 22),
              Text(getTranslated('ends_in', context)!,
                  style: textMedium.copyWith(
                      fontSize: 14, color: look.palette.mutedText)),
              const SizedBox(height: 6),
              TimeLeft(
                until: ends,
                isCounting: true,
                builder: (context, left) => _Clock(left!),
              ),
              const SizedBox(height: 14),
              Text(
                  '${getTranslated('until', context)} ${DateConverter.untilOf(ends)}',
                  style: textRegular.copyWith(
                      fontSize: 14, color: look.palette.mutedText)),
            ],
          ]),
        ),
        const SizedBox(width: 16),
        TimeLeft(
          until: ends,
          builder: (_, __) => DealCandle(
              left: ends == null ? 1 : DealCandle.leftOf(begins, ends)),
        ),
      ]),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock(this.left);

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shown = left < Duration.zero ? Duration.zero : left;

    return ThemeClock(
      left: shown,
      label: getTranslated('ends_in', context),
      ink: look.palette.text,
      quiet: look.palette.mutedText,
      hasDays: shown.inDays > 0,
      hasSeconds: shown.inDays == 0,
    );
  }
}

/// The candle is out: no deal runs, or this one has ended before the reader's eyes.
class _NoDeal extends StatelessWidget {
  const _NoDeal();

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: LavkooEmpty(
            scene: LavkooScene.candleOut,
            title: getTranslated('currently_no_offers_available', context)!,
            action: CustomButton(
              buttonText: getTranslated('browse_categories', context),
              onTap: RouterHelper.getCategoryScreenRoute,
            ),
          ),
        ),
      );
}
