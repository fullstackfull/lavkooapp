import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A payment that was started and is still undecided: its sum in the money it was paid in, the shop it is for, and that it is not paid again.
/// It asks the shop by itself, ever more seldom, and lets the page ask anew once the answer is there.
class OpenPaymentNotice extends StatefulWidget {
  const OpenPaymentNotice(this.payment,
      {super.key,
      required this.isOfThis,
      required this.onDecided,
      this.orderId});

  final OpenPayment payment;

  /// Whether it is for the basket on this page, which then offers no other way to pay. Another basket's only stands beside the ways.
  final bool isOfThis;

  /// The order that is still to be paid, where it is for one.
  final String? orderId;

  /// Its end is known: told whether it was paid, and the page asks the shop anew.
  final Future<void> Function(bool isPaid) onDecided;

  static const List<Duration> pauses = <Duration>[
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(seconds: 60),
  ];

  @override
  State<OpenPaymentNotice> createState() => _OpenPaymentNoticeState();
}

class _OpenPaymentNoticeState extends State<OpenPaymentNotice> {
  Timer? _next;
  int _asked = 0;
  bool _isAsking = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _wait() {
    if (_asked >= OpenPaymentNotice.pauses.length) return;
    _next = Timer(OpenPaymentNotice.pauses[_asked++], _ask);
  }

  Future<void> _ask() async {
    _next?.cancel();
    if (_isAsking) return;
    setState(() => _isAsking = true);
    final String? state = await context
        .read<CheckoutController>()
        .stateOfAPayment(widget.payment.id);
    if (!mounted) return;
    setState(() => _isAsking = false);

    if (state == null || state == 'waiting') {
      _wait();
      return;
    }
    await widget.onDecided(state == 'paid');
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;
    final String sum = inOnePiece(PriceConverter.sumAsTold(
        context, widget.payment.sum, widget.payment.currency));
    final String? market = widget.payment.market;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: LavkooPane(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          liveRegion: true,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.hourglass_top_rounded, color: palette.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    words(widget.payment.page != null
                        ? 'a_payment_of_yours_is_waiting'
                        : widget.isOfThis
                            ? 'confirming_your_payment'
                            : 'an_earlier_payment_is_still_being_confirmed'),
                    style: tajawalHeavy.copyWith(
                        fontSize: 16, height: 1.5, color: palette.text)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
                market == null
                    ? sum
                    : oneAfterAnother(context, [
                        StorefrontChooserSheet.nameOf(context, market),
                        keptApart(sum)
                      ]),
                style: textMedium.copyWith(
                    fontSize: 14, height: 1.6, color: palette.text)),
            if (widget.payment.page == null)
              Text(words('do_not_pay_for_it_again'),
                  style: textRegular.copyWith(
                      fontSize: 14, height: 1.6, color: palette.mutedText)),
            if (widget.payment.page case final page?) ...[
              const SizedBox(height: 12),
              CustomButton(
                  buttonText: words('go_on_with_it'),
                  onTap: () => RouterHelper.getDigitalPaymentScreenRoute(
                      url: page,
                      orderId: widget.orderId,
                      action: RouteAction.push)),
            ],
            if (widget.isOfThis) ...[
              const SizedBox(height: 12),
              CustomButton(
                  buttonText: words('check_again_now'),
                  isLoading: _isAsking,
                  onTap: _ask),
            ],
          ]),
        ),
      ),
    );
  }
}
