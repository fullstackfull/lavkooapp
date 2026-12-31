import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Where a coupon counts: with one shop, with all of them, or with the house itself.
String whereOf(BuildContext context, Coupons coupon) => coupon.seller != null
    ? coupon.seller?.shop?.name ?? ''
    : coupon.sellerId == 0
        ? getTranslated('on_all_shop', context)!
        : context.read<SplashController>().configModel?.inHouseShop?.name ??
            AppConstants.appName;

/// From how much it counts and until when.
List<String> termsOf(BuildContext context, Coupons coupon) => [
      '${getTranslated('available_from', context)} '
          '${inOnePiece(PriceConverter.convertPrice(context, coupon.minPurchase))}',
      if (DateTime.tryParse(coupon.planExpireDate ?? '') case final end?)
        '${getTranslated('valid_till', context)} ${DateConverter.estimatedDate(end)}',
    ];

/// A coupon as a ticket: what it takes off on the stub, and its code, its end and its terms on the part that is kept.
class CouponItemWidget extends StatelessWidget {
  const CouponItemWidget(
      {super.key,
      required this.coupons,
      this.fromCheckout = false,
      this.isInTheLight = false,
      this.isQuiet = false,
      this.onTake});

  final Coupons coupons;
  final bool fromCheckout;

  /// The one ticket of its page that lies under the lamp.
  final bool isInTheLight;

  /// One the basket is not large enough for yet.
  final bool isQuiet;

  /// Puts it in at once, where there is an order to put it in.
  final VoidCallback? onTake;

  /// A coupon for a first order says nothing to a customer who has had one.
  static bool isFor(BuildContext context, Coupons coupon) =>
      coupon.couponType != 'first_order' ||
      (context.read<ProfileController>().userInfoModel?.totalOrder ?? 0) == 0;

  @override
  Widget build(BuildContext context) {
    if (!isFor(context, coupons)) return const SizedBox.shrink();

    return CouponTicket(
      coupon: coupons,
      kind: isInTheLight
          ? PaneKind.lamp
          : isQuiet
              ? PaneKind.inset
              : PaneKind.solid,
      onTake: onTake,
      margin: fromCheckout
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.fromLTRB(
              LavkooPage.gutter, 0, LavkooPage.gutter, 14),
      title: whereOf(context, coupons),
      notes: termsOf(context, coupons),
    );
  }
}

/// What a coupon takes off on its stub; where, from how much and until when beside it; and its code,
/// one touch from being copied, or the whole ticket one touch from being put in.
class CouponTicket extends StatelessWidget {
  const CouponTicket(
      {super.key,
      required this.coupon,
      required this.title,
      required this.notes,
      this.onTake,
      this.kind = PaneKind.solid,
      this.margin = EdgeInsets.zero});

  final Coupons coupon;
  final String title;
  final List<String> notes;
  final VoidCallback? onTake;
  final PaneKind kind;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = kind == PaneKind.lamp ? look.garden.lampCardInk : null;

    return Padding(
      padding: margin,
      child: LavkooTicket(
        kind: kind,
        onTap: onTake,
        worth: CouponWorth(coupon, ink: ink),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 14, 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 15,
                    height: 1.4,
                    color: ink ?? look.palette.text)),
            const SizedBox(height: 2),
            for (final note in notes)
              Text(note,
                  style: textRegular.copyWith(
                      fontSize: 13.5,
                      height: 1.55,
                      color: ink ?? look.palette.mutedText)),
            const SizedBox(height: 8),
            if (onTake == null)
              LavkooCode(coupon.code ?? '')
            else
              _code(context, coupon.code ?? ''),
          ]),
        ),
      ),
    );
  }

  Widget _code(BuildContext context, String code) {
    final look = LavkooLook.of(context);

    return Row(children: [
      Expanded(
        child: Text(code,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: textBold.copyWith(
                fontSize: 14, letterSpacing: .6, color: look.palette.text)),
      ),
      const SizedBox(width: 10),
      Text(getTranslated('apply', context)!,
          style: textBold.copyWith(fontSize: 14, color: look.palette.primary)),
    ]);
  }
}

/// What a coupon takes off, as large as its stub allows.
class CouponWorth extends StatelessWidget {
  const CouponWorth(this.coupon, {super.key, this.size = 30, this.ink});

  final Coupons coupon;
  final double size;

  /// Of what is written, where the ticket is not the colour of the page.
  final Color? ink;

  /// A share without the noughts after its point.
  static String plain(double? share) => share == null
      ? ''
      : share == share.roundToDouble()
          ? share.toInt().toString()
          : '$share';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    if (coupon.couponType == 'free_delivery') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LavkooStill(LavkooScene.van, size: size * 2.1),
          Text(getTranslated('free_delivery', context)!,
              textAlign: TextAlign.center,
              style: textBold.copyWith(
                  fontSize: 14, height: 1.3, color: ink ?? look.palette.text)),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: LavkooMoney(
            coupon.discountType == 'percentage'
                ? AmountInWords.percent(plain(coupon.discount), language: AmountInWords.languageOf(context))
                : PriceConverter.convertPrice(context, coupon.discount),
            size: size,
            color: ink ?? look.garden.sandBright,
            smallColor: ink,
          ),
        ),
        Text(getTranslated('off', context)!,
            style: textMedium.copyWith(
                fontSize: 13.5,
                height: 1.4,
                color: ink ?? look.garden.secondInk)),
      ]),
    );
  }
}
