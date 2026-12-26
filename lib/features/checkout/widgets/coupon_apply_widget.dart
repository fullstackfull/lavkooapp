import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/checkout/widgets/coupon_bottom_sheet_widget.dart';
import 'package:provider/provider.dart';

class CouponApplyWidget extends StatelessWidget {
  final TextEditingController couponController;
  final double orderAmount;
  const CouponApplyWidget(
      {super.key, required this.couponController, required this.orderAmount});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Consumer<CouponController>(builder: (context, coupon, _) {
      final isApplied = coupon.discount != null && coupon.discount != 0;

      return LavkooPanel(
        padding: EdgeInsets.zero,
        child: isApplied
            ? Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 10),
                child: Row(children: [
                  Icon(Icons.check_circle_rounded,
                      size: 22, color: palette.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(getTranslated('coupon_applied', context)!,
                              style: textBold.copyWith(
                                  fontSize: 14.5, color: palette.text)),
                          Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(coupon.couponCode,
                                    style: textMedium.copyWith(
                                        fontSize: 13,
                                        color: palette.mutedText)),
                                Text(
                                    getTranslated('coupon_takes_off', context)!
                                        .replaceFirst(
                                            '%s',
                                            PriceConverter.convertPrice(
                                                context, coupon.discount)),
                                    style: textBold.copyWith(
                                        fontSize: 13.5,
                                        color: palette.success)),
                              ]),
                        ]),
                  ),
                  IconButton(
                    tooltip: getTranslated('remove', context),
                    onPressed: () => coupon.removeCoupon(),
                    icon: Icon(Icons.close_rounded, color: palette.mutedText),
                  ),
                ]),
              )
            : LavkooRow(
                icon: Icons.confirmation_number_outlined,
                title: getTranslated('add_coupon', context)!,
                onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) =>
                        CouponBottomSheetWidget(orderAmount: orderAmount)),
              ),
      );
    });
  }
}
