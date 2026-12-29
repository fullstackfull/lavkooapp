import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The slip of a transfer, which hangs out of the slot it was printed in: how much is sent, and to which account. Where another account is
/// taken, this one goes back in and the other's comes out.
class TransferSlip extends StatelessWidget {
  const TransferSlip({super.key, required this.amount, required this.method});

  /// As the customer reads it.
  final String amount;
  final OfflineMethods method;

  static const double _slot = 26;

  /// What the shop calls a field, `account_number` for instance, as a reader would write it.
  static String spoken(String? key) =>
      '${key ?? ''}'.replaceAll('_', ' ').capitalize();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);

    return Stack(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, _slot / 2, 14, 0),
        child: ClipRect(
          clipper: const _BelowTheSlot(),
          child: AnimatedSwitcher(
            duration:
                motion.distance > 0 ? motion.duration * 2.4 : Duration.zero,
            switchInCurve: const Interval(.5, 1, curve: Curves.easeOutCubic),
            switchOutCurve: const Interval(.5, 1, curve: Curves.easeInCubic),
            layoutBuilder: (now, before) => Stack(
                alignment: Alignment.topCenter,
                children: [...before, if (now != null) now]),
            transitionBuilder: (paper, isOut) => SlideTransition(
                position: Tween(begin: const Offset(0, -1), end: Offset.zero)
                    .animate(isOut),
                child: paper),
            child: LavkooPane(
              key: ValueKey(method.id),
              kind: PaneKind.solid,
              outline: const ReceiptOutline(radius: 0),
              padding: const EdgeInsets.fromLTRB(20, 34, 20, 30),
              child: _written(context, look),
            ),
          ),
        ),
      ),
      SizedBox(
        height: _slot,
        width: double.infinity,
        child: DecoratedBox(
          decoration: PaneDecoration.of(look.night,
              kind: PaneKind.stage, outline: RoundOutline.all(_slot / 2)),
          child: Center(
            child: FractionallySizedBox(
              widthFactor: .93,
              child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                      color: look.garden.lampInk,
                      borderRadius: BorderRadius.circular(2))),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _written(BuildContext context, LavkooLook look) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(getTranslated('amount', context)!,
            textAlign: TextAlign.center,
            style: textMedium.copyWith(
                fontSize: 15, color: look.palette.mutedText)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: LavkooMoney(amount, size: 44, color: look.palette.text),
        ),
        const SizedBox(height: 18),
        const LavkooDots(),
        const SizedBox(height: 18),
        Text(getTranslated('pay_on_this_account', context)!,
            style:
                textBold.copyWith(fontSize: 14.5, color: look.garden.sandText)),
        Text(method.methodName ?? '',
            style: tajawalBlack.copyWith(
                fontSize: 20, height: 1.45, color: look.palette.text)),
        const SizedBox(height: 6),
        for (final field in method.methodFields ?? const <MethodFields>[])
          _field(look, spoken(field.inputName), field.inputData ?? ''),
      ]);

  /// A number is copied with a touch; a name is only read.
  Widget _field(LavkooLook look, String name, String value) =>
      value.contains(RegExp(r'\d'))
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(name,
                        textDirection: directionOf(name),
                        style: textRegular.copyWith(
                            fontSize: 14, color: look.palette.mutedText)),
                    const SizedBox(height: 4),
                    LavkooCode(value, size: 16),
                  ]),
            )
          : LavkooFact(name, value);
}

/// Nothing of the paper is seen over the slot, and its shadow below it stays.
class _BelowTheSlot extends CustomClipper<Rect> {
  const _BelowTheSlot();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-30, 0, size.width + 30, size.height + 40);

  @override
  bool shouldReclip(_BelowTheSlot old) => false;
}
