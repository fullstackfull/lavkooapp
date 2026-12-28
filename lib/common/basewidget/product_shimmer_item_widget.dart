import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// The shape of a product's card on its way: its photograph, whose it is, its name and its price, on
/// the pane the shop's cards stand on.
class ProductShimmerItemWidget extends StatelessWidget {
  const ProductShimmerItemWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final kind = look.components.productCard;
    final corners = RoundOutline(look.cardCorners);

    final card = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.all(kind == LookProductCard.framed ? 8 : 0),
            child: LavkooBone(
              outline: switch (kind) {
                LookProductCard.signature => RoundOutline(look.cardCorners
                    .copyWith(
                        bottomLeft: Radius.zero, bottomRight: Radius.zero)),
                LookProductCard.minimal =>
                  NicheOutline(foot: look.shape.radiusCard.clamp(0, 24)),
                LookProductCard.framed => RoundOutline(look.innerCorners),
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LavkooBone.line(11, share: .4),
              const SizedBox(height: 9),
              LavkooBone.line(13),
              const SizedBox(height: 7),
              LavkooBone.line(13, share: .6),
              const SizedBox(height: 18),
              LavkooBone.line(17, share: .5),
              if (LavkooProductCard.writesItsAction(look)) ...[
                const SizedBox(height: 12),
                LavkooBone(
                    height: LavkooProductCard.actionHeight,
                    outline: RoundOutline.all(look.shape.radiusButton)),
              ],
            ],
          ),
        ),
      ],
    );

    return kind == LookProductCard.minimal
        ? card
        : DecoratedBox(
            decoration: PaneDecoration.of(look, outline: corners), child: card);
  }
}
