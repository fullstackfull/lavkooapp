import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/checkout/widgets/coupon_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_flash.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The place of a coupon in an order: a ticket that asks for one, or the one that is in, with what
/// it takes off.
class CouponApplyWidget extends StatelessWidget {
  final TextEditingController couponController;
  final double orderAmount;
  const CouponApplyWidget(
      {super.key, required this.couponController, required this.orderAmount});

  static const double _stub = .2;

  void _ask(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => CouponBottomSheetWidget(
            orderAmount: orderAmount, typed: couponController),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 6, LavkooPage.gutter, 14),
        child: Consumer<CouponController>(
          builder: (context, coupon, _) => LavkooFlash(
            of: coupon.isApplied ? coupon.couponCode : null,
            outline: const TicketOutline(tearAt: _stub),
            child: LavkooTicket(
              worthShare: _stub,
              worth: coupon.isApplied
                  ? const LavkooFilled(LavkooFill.done, size: Size.square(26))
                  : Icon(Icons.confirmation_number_outlined,
                      size: 25, color: LavkooLook.of(context).garden.sand),
              onTap: coupon.isApplied ? null : () => _ask(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 66),
                child: AnimatedSwitcher(
                  duration: LavkooMotion.of(context).duration,
                  child: coupon.isApplied
                      ? _Applied(coupon: coupon)
                      : const _Asked(),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Asked extends StatelessWidget {
  const _Asked();

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 14, 8),
      child: Row(children: [
        Expanded(
          child: Text(getTranslated('add_coupon', context)!,
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
        ),
        Icon(forwardChevron(context), size: 20, color: palette.mutedText),
      ]),
    );
  }
}

class _Applied extends StatelessWidget {
  const _Applied({required this.coupon});

  final CouponController coupon;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
      child: Row(children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(getTranslated('coupon_applied', context)!,
                      style:
                          textBold.copyWith(fontSize: 15, color: palette.text)),
                  Text(coupon.couponCode,
                      textDirection: TextDirection.ltr,
                      style: textMedium.copyWith(
                          fontSize: 13.5,
                          letterSpacing: .6,
                          color: look.garden.secondInk)),
                ],
              ),
              Text(
                getTranslated('coupon_saves', context)!.replaceFirst(
                    '{amount}',
                    inOnePiece(
                        PriceConverter.convertPrice(context, coupon.discount))),
                style: textMedium.copyWith(
                    fontSize: 14, height: 1.5, color: look.garden.good),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: getTranslated('remove', context),
          onPressed: coupon.removeCoupon,
          icon: Icon(Icons.close_rounded, size: 20, color: palette.mutedText),
        ),
      ]),
    );
  }
}
