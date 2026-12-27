import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/home/shimmers/wallet_bonus_shimmer.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class WalletBonusWidget extends StatelessWidget {
  const WalletBonusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletController>();
    if (wallet.walletBonusModel == null) {
      return const Padding(
          padding: EdgeInsets.only(bottom: 18),
          child: WalletBonusListShimmer());
    }
    final bonuses = wallet.walletBonusModel?.bonusList ?? const [];
    if (bonuses.isEmpty) return const SizedBox.shrink();

    final look = LavkooLook.of(context);
    final palette = look.palette;
    final text = MediaQuery.textScalerOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(children: [
        CarouselSlider.builder(
          options: CarouselOptions(
            height: 58 + text.scale(118),
            viewportFraction: bonuses.length == 1 ? 1 : .88,
            // Nothing slides on its own where the look, the shopper or the phone asks for stillness.
            autoPlay: bonuses.length > 1 && LavkooMotion.of(context).continuous,
            enableInfiniteScroll: false,
            padEnds: false,
            onPageChanged: (index, _) => wallet.setCurrentIndex(index),
          ),
          itemCount: bonuses.length,
          itemBuilder: (context, index, _) {
            final bonus = bonuses[index];
            final amount = bonus.bonusType == 'fixed'
                ? PriceConverter.convertPrice(context, bonus.bonusAmount)
                : '${bonus.bonusAmount?.toStringAsFixed(bonus.bonusAmount! % 1 == 0 ? 0 : 1)}%';

            return Container(
              margin: EdgeInsetsDirectional.only(
                  start: 16, end: index == bonuses.length - 1 ? 16 : 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: .16),
                  borderRadius: look.cardCorners,
                  border:
                      Border.all(color: palette.accent.withValues(alpha: .5))),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const LavkooMark(icon: Icons.redeem_rounded, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${bonus.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tajawalHeavy.copyWith(
                              fontSize: 16, color: palette.text)),
                      const SizedBox(height: 4),
                      Text(
                          getTranslated('wallet_bonus_offer', context)!
                              .replaceAll('{least}',
                                  '\u2066${PriceConverter.convertPrice(context, bonus.minAddMoneyAmount)}\u2069')
                              .replaceAll('{bonus}', '\u2066$amount\u2069'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textRegular.copyWith(
                              fontSize: 13, height: 1.45, color: palette.text)),
                      if ((bonus.description ?? '').isNotEmpty)
                        Text('${bonus.description}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textRegular.copyWith(
                                fontSize: 12, color: palette.mutedText)),
                      if (bonus.endDateTime case final end?)
                        Text(
                            '${getTranslated('valid_till', context)} '
                            '${DateConverter.dateTimeStringToDateTime(end)}',
                            style: textBold.copyWith(
                                fontSize: 12, color: palette.mutedText)),
                    ],
                  ),
                ),
              ]),
            );
          },
        ),
        if (bonuses.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: ThemeCarouselDots(
                count: bonuses.length, activeIndex: wallet.currentIndex),
          ),
      ]),
    );
  }
}
