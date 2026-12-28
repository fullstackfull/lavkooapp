import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_flower.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/placed_order.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The shop has taken the order: a flower of light opens over the paper that says which order it is, and from here the customer
/// follows exactly that one or goes on looking.
class OrderPlacedScreen extends StatelessWidget {
  const OrderPlacedScreen({super.key});

  static void _goHome() => RouterHelper.getDashboardRoute(
      action: RouteAction.pushNamedAndRemoveUntil, page: 'home');

  @override
  Widget build(BuildContext context) {
    final order = context.read<CheckoutController>().placedOrder;
    final isGuest = !context.read<AuthController>().isLoggedIn();
    final night = LavkooLook.of(context).night;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => _goHome(),
      child: LavkooNight(
        child: LavkooToTheEdge(
          color: PaneDecoration.stageOf(night).colors.last,
          child: Scaffold(
            backgroundColor: night.palette.background,
            body: DecoratedBox(
              decoration:
                  BoxDecoration(gradient: PaneDecoration.stageOf(night)),
              child: Stack(children: [
                const Positioned.fill(
                  child: LavkooStageLight(
                      light: StageLight(floor: .4, spread: 1.1, strength: .8)),
                ),
                SafeArea(
                  child: Column(children: [
                    Expanded(child: _Thanks(order, isGuest: isGuest)),
                    _WaysOn(order, isGuest: isGuest),
                  ]),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: LavkooRoundButton(
                        icon: Icons.close_rounded,
                        label: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        onTap: _goHome),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks(this.order, {required this.isGuest});

  final PlacedOrder order;
  final bool isGuest;

  static const LinearGradient _softEdges = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [
        0,
        .02,
        .95,
        1
      ],
      colors: [
        Colors.transparent,
        Colors.black,
        Colors.black,
        Colors.transparent
      ]);

  /// What the thanks and the paper take of the height. The flower steps back before them, so that a small phone shows the number and the
  /// amount at once as well.
  double get _words =>
      420 + (order.isSeveral ? 40.0 * order.numbers.length : 0);

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final headline = getTranslated(
        order.hasOpenedAccount
            ? 'order_placed_Account_Created'
            : 'thanks_for_the_order',
        context)!;
    final said = [
      if (isGuest) ...[
        'your_order_placed_and_it_will_process',
        'you_can_use_this_id_to_track',
      ] else
        'your_order_placed',
    ];

    return LayoutBuilder(
      builder: (context, box) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: _softEdges.createShader,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(children: [
            LavkooFlower(
                size: math
                    .min(box.maxHeight * .42, box.maxHeight - _words)
                    .clamp(104.0, 300.0),
                label: headline),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(headline,
                  textAlign: TextAlign.center,
                  style: tajawalBlack.copyWith(
                      fontSize: 29, height: 1.3, color: night.palette.text)),
            ),
            const SizedBox(height: 8),
            LavkooEvenLines(Text(
              said.map((key) => getTranslated(key, context)).join(' '),
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.65, color: night.palette.mutedText),
            )),
            const SizedBox(height: 22),
            if (order.numbers.isNotEmpty) _Paper(order, isGuest: isGuest),
          ]),
        ),
      ),
    );
  }
}

/// Which order it is, what is in it and what it comes to.
class _Paper extends StatelessWidget {
  const _Paper(this.order, {required this.isGuest});

  final PlacedOrder order;
  final bool isGuest;

  static const int _mostPhotos = 4;

  @override
  Widget build(BuildContext context) {
    final amount = order.amount;

    return LavkooPane(
      kind: PaneKind.solid,
      outline: const ReceiptOutline(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (order.photos.isNotEmpty) ...[
          _Photos(order.photos.take(_mostPhotos).toList(), order.pieces),
          const SizedBox(height: 14),
          const LavkooDots(),
          const SizedBox(height: 8),
        ],
        if (order.isSeveral) const _WhySeveral(),
        for (final number in order.numbers)
          _Number(number, isGuest: isGuest, isAlone: !order.isSeveral),
        if (amount != null) ...[
          const SizedBox(height: 8),
          const LavkooDots(),
          const SizedBox(height: 5),
          LavkooSumLine(
              LavkooSum(
                  order.payment ?? getTranslated('total_payable', context)!,
                  amount),
              isTotal: true),
        ],
      ]),
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos(this.photos, this.pieces);

  final List<String> photos;
  final int? pieces;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final photo in photos)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LavkooNiche(
              width: 48,
              height: 60,
              child: CustomImageWidget(image: photo, drawnWidth: 48),
            ),
          ),
        Expanded(
          child: Text(
            pieces == null ? '' : countOfPieces(context, pieces!),
            textAlign: TextAlign.end,
            style: textBold.copyWith(
                fontSize: 15, color: LavkooLook.of(context).palette.text),
          ),
        ),
      ]);
}

/// Whoever bought one basket is given three numbers: this says why.
class _WhySeveral extends StatelessWidget {
  const _WhySeveral();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          getTranslated('each_shop_has_an_order_of_its_own', context)!,
          style: textRegular.copyWith(
              fontSize: 14,
              height: 1.6,
              color: LavkooLook.of(context).palette.mutedText),
        ),
      );
}

/// The number the customer names when they ask about the order. It is copied with one touch; a guest, who has no list of orders to
/// find it in again, takes the invoice from here as well.
class _Number extends StatelessWidget {
  const _Number(this.number, {required this.isGuest, required this.isAlone});

  final int number;
  final bool isGuest;

  /// Whether it is the only one, and says what it is.
  final bool isAlone;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(
        text: '${getTranslated('order_id', Get.context!)}#$number'));
    if (!context.mounted) return;
    showCustomSnackBarWidget(getTranslated('copied', context), context,
        snackBarType: SnackBarType.success);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (isAlone)
            Text(getTranslated('order_id', context)!,
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.4, color: look.palette.mutedText)),
          Text('#$number',
              textDirection: TextDirection.ltr,
              style: look.figure(30, color: look.palette.text)),
        ]),
      ),
      if (isGuest) _Invoice(number),
      IconButton(
        tooltip: getTranslated('copy', context),
        onPressed: () => _copy(context),
        icon: Icon(Icons.copy_rounded, size: 21, color: look.palette.primary),
      ),
    ]);
  }
}

class _Invoice extends StatefulWidget {
  const _Invoice(this.number);

  final int number;

  @override
  State<_Invoice> createState() => _InvoiceState();
}

class _InvoiceState extends State<_Invoice> {
  bool _isFetched = false;

  Future<void> _fetch() async {
    setState(() => _isFetched = true);
    await context
        .read<OrderDetailsController>()
        .getOrderInvoice('${widget.number}', context);
    if (mounted) setState(() => _isFetched = false);
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: getTranslated('download_invoice_title', context),
        onPressed: _isFetched ? null : _fetch,
        icon: _isFetched
            ? const LavkooRings(width: 22)
            : Icon(Icons.download_rounded,
                size: 22, color: LavkooLook.of(context).palette.primary),
      );
}

/// Follow the order, or go on looking. More than one order is followed from the list of them; a guest follows theirs by its number.
class _WaysOn extends StatelessWidget {
  const _WaysOn(this.order, {required this.isGuest});

  final PlacedOrder order;
  final bool isGuest;

  void _follow() {
    if (isGuest) {
      RouterHelper.getGuestTrackOrderRoute(action: RouteAction.pushReplacement);
    } else if (order.numbers.length == 1) {
      RouterHelper.getOrderDetailsScreenRoute(
          action: RouteAction.pushReplacement, orderId: order.numbers.single);
    } else {
      RouterHelper.getOrderScreenRoute(
          action: RouteAction.pushReplacement, fromPlaceOrder: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: Column(children: [
        SizedBox(
          width: double.infinity,
          child: LavkooButton(
              look: night,
              height: 54,
              label: order.isSeveral
                  ? getTranslated('track_orders', context)!
                  : getTranslated('track_order', context)!,
              onTap: _follow),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: LavkooButton(
              look: night,
              isQuiet: true,
              label: getTranslated('explore_more_items', context)!,
              onTap: OrderPlacedScreen._goHome),
        ),
      ]),
    );
  }
}
