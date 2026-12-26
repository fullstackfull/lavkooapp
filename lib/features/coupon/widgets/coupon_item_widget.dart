import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A coupon as a ticket: what it takes off on the stub, and its code, its end and its terms on the part that is kept.
class CouponItemWidget extends StatelessWidget {
  const CouponItemWidget(
      {super.key,
      required this.coupons,
      this.fromCheckout = false,
      this.onCopy});

  final Coupons coupons;
  final bool fromCheckout;
  final Function(String?)? onCopy;

  @override
  Widget build(BuildContext context) {
    final coupon = coupons;
    // A coupon for a first order says nothing to a customer who has had one.
    if (coupon.couponType == 'first_order' &&
        (context.read<ProfileController>().userInfoModel?.totalOrder ?? 0) >
            0) {
      return const SizedBox.shrink();
    }

    return CouponTicket(
      coupon: coupon,
      onCopy: onCopy,
      margin: fromCheckout
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.fromLTRB(16, 0, 16, 14),
      title: coupon.seller != null
          ? coupon.seller?.shop?.name ?? ''
          : coupon.sellerId == 0
              ? getTranslated('on_all_shop', context)!
              : context
                      .read<SplashController>()
                      .configModel
                      ?.inHouseShop
                      ?.name ??
                  AppConstants.appName,
      notes: [
        '${getTranslated('available_from', context)} '
            '${PriceConverter.convertPrice(context, coupon.minPurchase)}',
        if (DateTime.tryParse(coupon.planExpireDate ?? '') case final end?)
          '${getTranslated('valid_till', context)} ${DateConverter.dayOf(end)}',
      ],
    );
  }
}

/// What a coupon takes off on its stub; where, from how much and until when beside it; and its code, one touch from being copied.
class CouponTicket extends StatefulWidget {
  const CouponTicket(
      {super.key,
      required this.coupon,
      required this.title,
      required this.notes,
      this.onCopy,
      this.margin = EdgeInsets.zero});

  final Coupons coupon;
  final String title;
  final List<String> notes;
  final Function(String?)? onCopy;
  final EdgeInsetsGeometry margin;

  @override
  State<CouponTicket> createState() => _CouponTicketState();
}

class _CouponTicketState extends State<CouponTicket> {
  bool _isCopied = false;

  Future<void> _copy() async {
    widget.onCopy?.call(widget.coupon.code);
    await Clipboard.setData(ClipboardData(text: widget.coupon.code ?? ''));
    if (!mounted) return;
    setState(() => _isCopied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    final coupon = widget.coupon;
    final isFirstOrder = coupon.couponType == 'first_order';
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isFree = coupon.couponType == 'free_delivery';
    final isShare = coupon.discountType == 'percentage';
    const stub = 116.0;

    return Padding(
      padding: widget.margin,
      child: CustomPaint(
        painter: _TicketPainter(
            ground: palette.surface,
            line: palette.border,
            corner: look.shape.radiusCard.clamp(0, 22),
            stub: stub,
            isRtl: Directionality.of(context) == TextDirection.rtl),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: stub,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                          isFree
                              ? Icons.local_shipping_outlined
                              : isFirstOrder
                                  ? Icons.celebration_outlined
                                  : Icons.sell_outlined,
                          size: 24,
                          color: palette.accent),
                      const SizedBox(height: 8),
                      if (isFree)
                        Text(getTranslated('free_delivery', context)!,
                            textAlign: TextAlign.center,
                            style: tajawalHeavy.copyWith(
                                fontSize: 15,
                                height: 1.4,
                                color: palette.primary))
                      else ...[
                        FittedBox(
                          child: Text(
                              isShare
                                  ? '${_plain(coupon.discount)}%'
                                  : PriceConverter.convertPrice(
                                      context, coupon.discount),
                              style: tajawalBlack.copyWith(
                                  fontSize: 26,
                                  height: 1.2,
                                  color: palette.primary)),
                        ),
                        Text(getTranslated('off', context)!,
                            style: textMedium.copyWith(
                                fontSize: 13, color: palette.mutedText)),
                      ],
                    ]),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 14, 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 14.5,
                              height: 1.4,
                              color: palette.text)),
                      const SizedBox(height: 4),
                      for (final note in widget.notes)
                        Text(note,
                            style: textRegular.copyWith(
                                fontSize: 12.5,
                                height: 1.5,
                                color: palette.mutedText)),
                      const SizedBox(height: 10),
                      _code(look, coupon.code ?? ''),
                    ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// A share without the noughts after its point.
  static String _plain(double? share) => share == null
      ? ''
      : share == share.roundToDouble()
          ? share.toInt().toString()
          : '$share';

  Widget _code(LavkooLook look, String code) {
    final palette = look.palette;

    return Semantics(
      button: true,
      label: '${getTranslated('copy', context)} $code',
      excludeSemantics: true,
      child: InkWell(
        onTap: _copy,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Expanded(
              child: Text(code,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  overflow: TextOverflow.ellipsis,
                  style: textBold.copyWith(
                      fontSize: 15, letterSpacing: .8, color: palette.primary)),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: LavkooMotion.of(context).duration * .6,
              child: Row(
                key: ValueKey(_isCopied),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_isCopied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 17,
                      color: _isCopied ? palette.success : palette.mutedText),
                  const SizedBox(width: 6),
                  Text(getTranslated(_isCopied ? 'copied' : 'copy', context)!,
                      style: textMedium.copyWith(
                          fontSize: 12.5,
                          color:
                              _isCopied ? palette.success : palette.mutedText)),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The paper of the ticket, with the two bites where the stub is torn off.
class _TicketPainter extends CustomPainter {
  const _TicketPainter(
      {required this.ground,
      required this.line,
      required this.corner,
      required this.stub,
      required this.isRtl});

  final Color ground;
  final Color line;
  final double corner;
  final double stub;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    const bite = 9.0;
    final tear = isRtl ? size.width - stub : stub;
    final paper = Path.combine(
      PathOperation.difference,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Offset.zero & size, Radius.circular(corner))),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(tear, 0), radius: bite))
        ..addOval(
            Rect.fromCircle(center: Offset(tear, size.height), radius: bite)),
    );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = line;

    canvas
      ..drawPath(paper, Paint()..color = ground)
      ..drawPath(paper, edge);
    for (var at = bite + 5; at < size.height - bite - 5; at += 9) {
      canvas.drawLine(Offset(tear, at), Offset(tear, at + 4), edge);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter old) =>
      old.ground != ground ||
      old.line != line ||
      old.corner != corner ||
      old.isRtl != isRtl;
}
