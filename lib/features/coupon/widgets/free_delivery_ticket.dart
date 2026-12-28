import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A ticket for a delivery without its fee: the van above, and the code on what is torn off.
class FreeDeliveryTicket extends StatelessWidget {
  const FreeDeliveryTicket(this.coupon, {super.key});

  final Coupons coupon;

  static const double _width = 204;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return SizedBox(
      width: _width,
      child: LavkooTicket.standing(
        footHeight: 64,
        foot: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Center(child: LavkooCode(coupon.code ?? '')),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(child: LavkooStill(LavkooScene.van, size: 104)),
            Text(whereOf(context, coupon),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.4, color: palette.text)),
            for (final term in termsOf(context, coupon))
              Text(term,
                  style: textRegular.copyWith(
                      fontSize: 13.5, height: 1.5, color: palette.mutedText)),
          ]),
        ),
      ),
    );
  }
}
