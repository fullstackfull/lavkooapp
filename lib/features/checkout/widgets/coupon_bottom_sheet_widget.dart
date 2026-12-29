import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where a coupon is put in: its code by hand, or one of the tickets the shop offers with one touch.
/// It stays open until the shop has answered, and says beside the field why one is not taken.
class CouponBottomSheetWidget extends StatefulWidget {
  final double orderAmount;

  /// What was typed the last time, so that it is still there.
  final TextEditingController? typed;
  const CouponBottomSheetWidget(
      {super.key, required this.orderAmount, this.typed});
  @override
  State<CouponBottomSheetWidget> createState() =>
      _CouponBottomSheetWidgetState();
}

class _CouponBottomSheetWidgetState extends State<CouponBottomSheetWidget> {
  late final TextEditingController _code =
      widget.typed ?? TextEditingController();
  final GlobalKey<FormState> _form = GlobalKey();
  final GlobalKey _field = GlobalKey();
  String? _refusal;
  int _refusals = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final coupon = context.read<CouponController>();
      if (coupon.availableCouponList == null) coupon.getAvailableCouponList();
    });
  }

  Future<void> _put(CouponController coupon) async {
    final code = _code.text.trim();
    if (code.isEmpty || coupon.isLoading) return;
    _say(null);
    final refusal = await coupon.applyCoupon(context, code, widget.orderAmount);
    if (!mounted) return;
    if (refusal == null) {
      LavkooTouch.success();
      Navigator.of(context).pop();
      return;
    }
    LavkooTouch.error();
    _refusals++;
    _say(refusal);
    if (_field.currentContext case final field? when field.mounted) {
      Scrollable.ensureVisible(field,
          duration: LavkooMotion.of(context).duration);
    }
  }

  void _say(String? refusal) {
    setState(() => _refusal = refusal);
    _form.currentState?.validate();
  }

  @override
  void dispose() {
    if (widget.typed == null) _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CouponController>(builder: (context, coupon, _) {
      return LavkooSheet(
        title: getTranslated('have_a_coupon', context),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            key: _field,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LavkooShake(refusals: _refusals, child: _byHand(coupon)),
          ),
          LavkooHeading(getTranslated('available_promo', context)!,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12)),
          _offers(context, coupon),
        ]),
      );
    });
  }

  Widget _byHand(CouponController coupon) => Form(
        key: _form,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: CustomTextFieldWidget(
              controller: _code,
              hintText: getTranslated('enter_coupon', context),
              labelText: getTranslated('enter_coupon', context),
              inputAction: TextInputAction.done,
              validator: (_) => _refusal,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 104,
            child: LavkooButton(
              look: LavkooLook.of(context),
              label: getTranslated('apply', context)!,
              stage: coupon.isLoading ? ButtonStage.working : ButtonStage.ready,
              height: 52,
              onTap: () => _put(coupon),
            ),
          ),
        ]),
      );

  Widget _offers(BuildContext context, CouponController coupon) {
    final offers = coupon.availableCouponList;
    if (offers == null) {
      return const LavkooSkeleton(
          count: 2, height: 96, padding: EdgeInsets.symmetric(horizontal: 20));
    }
    if (offers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Text(getTranslated('no_coupon_for_you_now', context)!,
            style: textRegular.copyWith(
                fontSize: 14.5,
                height: 1.6,
                color: LavkooLook.of(context).palette.mutedText)),
      );
    }

    bool isTooLarge(Coupons offer) =>
        (offer.minPurchase ?? 0) > widget.orderAmount;
    Widget ticket(Coupons offer) => CouponItemWidget(
          coupons: offer,
          fromCheckout: true,
          isQuiet: isTooLarge(offer),
          onTake: () {
            _code.text = offer.code ?? '';
            _put(coupon);
          },
        );
    final now = offers.where((offer) => !isTooLarge(offer));
    final later = offers.where(isTooLarge).toList()
      ..sort((one, other) => one.minPurchase!.compareTo(other.minPurchase!));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final offer in now) ticket(offer),
        if (later.any((offer) => CouponItemWidget.isFor(context, offer)))
          LavkooHeading(getTranslated('for_a_larger_basket', context)!,
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 12)),
        for (final offer in later) ticket(offer),
      ]),
    );
  }
}
