import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/look_shimmer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The shape of a product card on its way: its photo, its name, its price and its button.
class ProductShimmerItemWidget extends StatelessWidget {
  const ProductShimmerItemWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    Widget bone(double height, {double share = 1, double corner = 6}) =>
        FractionallySizedBox(
          widthFactor: share,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: BorderRadius.circular(corner)),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: look.card.copyWith(boxShadow: const []),
      child: LookShimmer(
        baseColor: palette.surfaceAlt,
        highlightColor: palette.surface,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                  color: palette.surfaceAlt, borderRadius: look.innerCorners),
            ),
          ),
          const SizedBox(height: 12),
          bone(12),
          const SizedBox(height: 8),
          bone(12, share: .6),
          const SizedBox(height: 14),
          bone(34, corner: look.shape.radiusButton.clamp(0, 17)),
        ]),
      ),
    );
  }
}
