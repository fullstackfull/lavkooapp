import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The page of the provider who takes the money, in a window of its own. The night around it is the shop's, and says what is being paid,
/// so that the customer sees where the shop ends and the provider begins.
class ProviderWindow extends StatelessWidget {
  const ProviderWindow({
    super.key,
    required this.child,
    required this.isLoading,
    required this.onClose,
    this.confirming,
    this.amount,
  });

  final Widget child;
  final bool isLoading;
  final VoidCallback onClose;

  /// What is said over the window while the shop asks the provider how the payment ended.
  final String? confirming;

  /// What is being paid, where that is known.
  final double? amount;

  static const Radius _corner = Radius.circular(26);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final night = look.night;
    final confirming = this.confirming;

    return LavkooToTheEdge(
      color: look.palette.background,
      child: Scaffold(
        backgroundColor: night.palette.background,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: PaneDecoration.stageOf(night)),
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              LavkooNight(child: _Head(amount: amount, onClose: onClose)),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: _corner),
                  child: ColoredBox(
                    color: look.palette.background,
                    child: Stack(children: [
                      child,
                      if (isLoading)
                        const Center(child: LavkooRings(width: 84)),
                      if (confirming != null)
                        Positioned.fill(child: _Confirming(confirming)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.amount, required this.onClose});

  final double? amount;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final amount = this.amount;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 20, 14),
      child: Row(children: [
        LavkooRoundButton(
            icon: Icons.close_rounded,
            label: MaterialLocalizations.of(context).closeButtonTooltip,
            onTap: onClose),
        const SizedBox(width: 12),
        Expanded(
          child: Row(children: [
            Flexible(
              child: Text(getTranslated('payment', context)!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tajawalBlack.copyWith(
                      fontSize: 20, color: night.palette.text)),
            ),
            const SizedBox(width: 8),
            Icon(Icons.lock_outline_rounded,
                size: 19, color: night.garden.sandBright),
          ]),
        ),
        if (amount != null) ...[
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: LavkooMoney(PriceConverter.convertPrice(context, amount),
                  size: 23, color: night.palette.text),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Confirming extends StatelessWidget {
  const _Confirming(this.what);

  final String what;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return LavkooNight(
      child: DecoratedBox(
        decoration: BoxDecoration(
            color: night.palette.background,
            gradient: PaneDecoration.stageOf(night)),
        child: Stack(children: [
          const Positioned.fill(
              child: LavkooStageLight(
                  light: StageLight(floor: .52, spread: .9, strength: .8))),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const LavkooFilmStrip(LavkooFilm.sandTurn, height: 170),
                const SizedBox(height: 22),
                Text(getTranslated(what, context)!,
                    textAlign: TextAlign.center,
                    style: tajawalBlack.copyWith(
                        fontSize: 23, height: 1.4, color: night.palette.text)),
                const SizedBox(height: 10),
                Text(
                    getTranslated(
                        'we_are_confirming_your_payment_do_not_pay_again',
                        context)!,
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 15,
                        height: 1.75,
                        color: night.palette.mutedText)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
