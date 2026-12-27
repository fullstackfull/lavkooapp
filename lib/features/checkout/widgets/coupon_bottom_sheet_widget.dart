import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:provider/provider.dart';

class CouponBottomSheetWidget extends StatefulWidget {
  final double orderAmount;
  const CouponBottomSheetWidget({super.key, required this.orderAmount});
  @override
  State<CouponBottomSheetWidget> createState() =>
      _CouponBottomSheetWidgetState();
}

class _CouponBottomSheetWidgetState extends State<CouponBottomSheetWidget> {
  TextEditingController couponController = TextEditingController();

  void _apply(CouponController coupon) {
    if (couponController.text.isEmpty) return;
    coupon.applyCoupon(context, couponController.text, widget.orderAmount);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CouponController>(builder: (context, coupon, _) {
      final offers = coupon.availableCouponList;

      return LavkooSheet(
        title: getTranslated('available_promo', context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: CustomTextFieldWidget(
                  controller: couponController,
                  hintText: getTranslated('enter_coupon', context),
                  labelText: getTranslated('enter_coupon', context),
                  inputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 104,
                child: CustomButton(
                    buttonText: getTranslated('apply', context),
                    onTap: () => _apply(coupon)),
              ),
            ]),
            const SizedBox(height: 18),
            if (offers == null)
              const LavkooSkeleton(
                  count: 2, height: 96, padding: EdgeInsets.zero)
            else if (offers.isEmpty)
              const NoInternetOrDataScreenWidget(isNoInternet: false)
            else
              for (final offer in offers)
                CouponItemWidget(
                    coupons: offer,
                    fromCheckout: true,
                    onCopy: (code) => couponController.text = code ?? ''),
          ]),
        ),
      );
    });
  }
}
