import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/product/domain/models/shared_card.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Everybody who sells the article, each with what the chosen kind of it comes to at theirs. Another one chosen, their own product takes the
/// place of this page, with the same kind chosen on it.
class OtherSellers extends StatelessWidget {
  const OtherSellers({super.key, required this.card, required this.choice});

  final SharedCard card;
  final ProductChoice choice;

  void _choose(BuildContext context, SellersOffer offer) {
    LavkooTouch.selection();
    if (offer.kinds[choice.kind]?.name case final kind?) {
      context
          .read<ProductDetailsController>()
          .wish(productId: offer.productId, kind: kind);
    }
    RouterHelper.getProductDetailsRoute(
        action: RouteAction.pushReplacement,
        productId: offer.productId,
        slug: offer.slug);
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 13, height: 1.6, color: palette.mutedText);

    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LavkooHeading(getTranslated('who_sells_it', context)!,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              trailing: Text(countedWords(context, card.sellers, 'sellers'),
                  style: quiet)),
          if (card.reviews > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LavkooRated(average: card.rating, reviews: card.reviews),
                  Text(getTranslated('average_at_all_sellers', context)!,
                      style: quiet),
                ],
              ),
            ),
          const SizedBox(height: 10),
          LavkooPanel(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              for (final (place, offer) in card.offers.indexed) ...[
                if (place > 0) Divider(height: 1, color: palette.border),
                _Offer(
                    offer: offer,
                    kind: choice.kind,
                    onChoose: () => _choose(context, offer)),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(_rule(context), style: quiet),
          ),
        ],
      ),
    );
  }

  String _rule(BuildContext context) {
    final words = [
      for (final what in card.order)
        if (const ['price', 'rating', 'age'].contains(what))
          getTranslated('card_order_$what', context)!
    ];

    return [
      getTranslated('first_what_can_be_bought', context)!,
      if (words.isNotEmpty)
        getTranslated('then_counts', context)!
            .replaceFirst('%s', oneAfterAnother(context, words)),
      getTranslated('no_paid_place', context)!,
    ].join(' ');
  }
}

class _Offer extends StatelessWidget {
  const _Offer(
      {required this.offer, required this.kind, required this.onChoose});

  final SellersOffer offer;
  final String kind;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final chosen = offer.kinds[kind];
    final hasIt = offer.kinds.isEmpty || chosen != null;
    final isThere = offer.isThere && (chosen?.isThere ?? true);
    final small = textRegular.copyWith(
        fontSize: 13, height: 1.5, color: palette.mutedText);
    final trouble = !hasIt
        ? 'not_in_this_kind'
        : !isThere
            ? 'out_of_stock'
            : !offer.canBeBought
                ? 'shop_is_closed_now'
                : null;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: offer.isThis,
      child: InkWell(
        onTap: offer.isThis ? null : onChoose,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 16, 14),
          child: Row(children: [
            Icon(
                offer.isThis
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 22,
                color: offer.isThis ? palette.primary : palette.mutedText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(offer.seller,
                      textDirection: directionOf(offer.seller),
                      style: textBold.copyWith(
                          fontSize: 15, height: 1.4, color: palette.text)),
                  if (offer.rating > 0)
                    LavkooRated(average: offer.rating, reviews: offer.reviews),
                  Text(
                      trouble != null
                          ? getTranslated(trouble, context)!
                          : offer.delivery > 0
                              ? getTranslated('delivery_from', context)!
                                  .replaceFirst(
                                      '%s',
                                      PriceConverter.convertPrice(
                                          context, offer.delivery))
                              : getTranslated('free_delivery', context)!,
                      style: small),
                ],
              ),
            ),
            if (hasIt) ...[
              const SizedBox(width: 12),
              LavkooMoney(
                  PriceConverter.convertPrice(
                      context, chosen?.price ?? offer.price),
                  size: 19,
                  color: palette.text),
            ],
          ]),
        ),
      ),
    );
  }
}
