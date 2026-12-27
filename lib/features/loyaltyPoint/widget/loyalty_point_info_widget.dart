import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/common/page/lavkoo_balance.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/how_to_use_dialog_widget.dart';
import 'package:provider/provider.dart';

class LoyaltyPointInfoWidget extends StatelessWidget {
  const LoyaltyPointInfoWidget({super.key, this.onConvert});

  /// Turns points into money of the wallet; none where the shop does not do so.
  final VoidCallback? onConvert;

  @override
  Widget build(BuildContext context) {
    final points = context.select<ProfileController, double?>(
        (profile) => profile.userInfoModel?.loyaltyPoint);

    return LavkooBalance(
      label: getTranslated('your_points', context)!,
      amount: (points ?? 0).toStringAsFixed(0),
      unit: countedWords(context, points ?? 0, 'points'),
      note: const _EarnRate(),
      corner: IconButton(
        tooltip: getTranslated('how_it_works', context),
        onPressed: () => showModalBottomSheet(
            backgroundColor: Colors.transparent,
            context: context,
            builder: (_) => const HowToUseDialogWidget()),
        icon: Icon(Icons.info_outline_rounded, color: BrandColors.onPrimary),
      ),
      action: onConvert == null
          ? null
          : getTranslated('convert_to_currency', context),
      actionIcon: Icons.currency_exchange_rounded,
      onAction: onConvert,
    );
  }
}

/// What an order earns in the storefront the customer is on (E-02, J-V2): the one loyalty number they see BEFORE they buy.
///
/// The shop sends it per market, so a Kuwaiti customer reads Kuwait's rate. A shop that does not send it, or sends nothing useful, shows
/// no line at all rather than a zero -- "this order earns nothing" is a claim, and an older shop has not made it.
class _EarnRate extends StatelessWidget {
  const _EarnRate();

  @override
  Widget build(BuildContext context) {
    final double? rate =
        context.select<SplashController, double?>((SplashController splash) => splash.configModel?.loyaltyPointEarnRate);

    if (rate == null || rate <= 0) {
      return const SizedBox.shrink();
    }

    final String percentage = rate == rate.roundToDouble() ? rate.toStringAsFixed(0) : rate.toString();

    return Text(
        '$percentage% ${getTranslated('earned_on_every_order', context)}');
  }
}
