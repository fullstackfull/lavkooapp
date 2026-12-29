import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/how_to_use_dialog_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The points as what has been gathered in a bottle: full is as many as the shop turns into money at the least.
class LoyaltyPointInfoWidget extends StatelessWidget {
  const LoyaltyPointInfoWidget({super.key, this.onConvert});

  /// Turns points into money of the wallet; none where the shop does not do so.
  final VoidCallback? onConvert;

  static const double _bottle = 208;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final config = context.read<SplashController>().configModel;
    final points = context.select<ProfileController, double?>(
        (profile) => profile.userInfoModel?.loyaltyPoint);
    final least = config?.loyaltyPointMinimumPoint ?? 0;
    final worth = PriceConverter.worthOfPoints(context, points ?? 0,
        pointsPerUnit: config?.loyaltyPointExchangeRate);
    final missing = least - (points ?? 0);

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 18),
      light: const StageLight(at: .84, floor: .86, spread: .5, strength: 1),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Flexible(
                  child: Text(getTranslated('your_points', context)!,
                      style: textBold.copyWith(
                          fontSize: 15,
                          height: 1.4,
                          color: night.garden.sandBright)),
                ),
                LavkooRoundButton(
                  icon: Icons.info_outline_rounded,
                  label: getTranslated('how_it_works', context)!,
                  onTap: () => showModalBottomSheet(
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      context: context,
                      builder: (_) => const HowToUseDialogWidget()),
                ),
              ]),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: LavkooCount(
                    value: points ?? 0,
                    write: _whole,
                    text: _whole(points ?? 0),
                    style: night.figure(66, color: night.palette.text)),
              ),
              if (worth > 0) ...[
                const SizedBox(height: 2),
                Text(getTranslated('points_are_worth', context)!,
                    style: textMedium.copyWith(
                        fontSize: 14,
                        height: 1.5,
                        color: night.garden.secondInk)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LavkooMoney(
                      PriceConverter.getUnitCurrency(context, worth),
                      size: 24,
                      color: night.palette.text),
                ),
              ],
              const SizedBox(height: 16),
              if (onConvert != null && missing <= 0)
                LavkooButton(
                    look: night,
                    label: getTranslated('convert_to_currency', context)!,
                    onTap: onConvert)
              else if (onConvert != null)
                Text(
                    getTranslated('points_until_money', context)!.replaceAll(
                        '{points}', countedWords(context, missing, 'points')),
                    style: textBold.copyWith(
                        fontSize: 14.5,
                        height: 1.6,
                        color: night.palette.text)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        _Bottle(level: least > 0 ? (points ?? 0) / least : 1),
      ]),
    );
  }

  static String _whole(num points) => points.toStringAsFixed(0);
}

/// Fills once, as the page opens.
class _Bottle extends StatelessWidget {
  const _Bottle({required this.level});

  final double level;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(
          begin: motion.distance > 0 ? 0 : null, end: level.clamp(0.0, 1.0)),
      duration: motion.duration * 2.2,
      curve: motion.curve,
      builder: (context, level, _) => LavkooFilmStrip(LavkooFilm.bottleLevel,
          height: LoyaltyPointInfoWidget._bottle, level: level),
    );
  }
}

/// What an order earns in the storefront the customer is on (E-02, J-V2): the one loyalty number they see BEFORE they buy.
///
/// The shop sends it per market, so a Kuwaiti customer reads Kuwait's rate. A shop that does not send it, or sends nothing useful, shows
/// no line at all rather than a zero -- "this order earns nothing" is a claim, and an older shop has not made it.
class LoyaltyEarnRate extends StatelessWidget {
  const LoyaltyEarnRate({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final rate = context.select<SplashController, double?>(
        (splash) => splash.configModel?.loyaltyPointEarnRate);
    if (rate == null || rate <= 0) return const SizedBox.shrink();
    final share =
        rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : '$rate';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
      child: Row(children: [
        LavkooPane(
          kind: PaneKind.inset,
          outline: RoundOutline(look.innerCorners),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: LavkooMoney('$share%', size: 24, color: look.garden.sandText),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(getTranslated('earned_on_every_order', context)!,
              style: textMedium.copyWith(
                  fontSize: 14.5, height: 1.5, color: look.palette.text)),
        ),
      ]),
    );
  }
}
