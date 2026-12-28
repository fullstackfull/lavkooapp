import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/widgets/add_fund_dialogue_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_pocket.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The wallet itself: a card with the customer's money on it, standing in its pocket.
class WalletCardWidget extends StatelessWidget {
  const WalletCardWidget({super.key});

  static bool canAddFundToWallet(BuildContext context) {
    final config = context.read<SplashController>().configModel;

    return config?.addFundsToWallet == 1 &&
        (config?.digitalPayment ?? false) &&
        (config?.offeredPaymentMethods?.isNotEmpty ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 22),
      child: WalletPocket(
        card: const _Card(),
        front: canAddFundToWallet(context)
            ? LavkooButton(
                look: night,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: getTranslated('add_fund', context)!,
                onTap: () => AddFundDialogueWidget.show(context),
              )
            : Text(getTranslated('wallet_pays_at_checkout', context)!,
                textAlign: TextAlign.center,
                style: textMedium.copyWith(
                    fontSize: 14, height: 1.5, color: night.garden.secondInk)),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) {
    final ink = LavkooLook.of(context).garden.lampCardInk;
    final wallet = context.watch<WalletController>();
    final balance = wallet.walletTransactionModel?.totalWalletBalance ??
        (wallet.isLedgerMissing
            ? context.watch<ProfileController>().balance
            : null);

    return LavkooPane(
      kind: PaneKind.lamp,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(getTranslated('wallet_amount', context)!,
                style:
                    textBold.copyWith(fontSize: 15, height: 1.4, color: ink)),
          ),
          const LavkooBrand(height: 24, onDark: false, isMonogram: true),
        ]),
        const SizedBox(height: 6),
        SizedBox(
          height: 66,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            // A balance that is not known yet is no zero.
            child: balance != null
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LavkooMoney(
                        PriceConverter.convertPrice(context, balance),
                        size: 50,
                        color: ink,
                        smallColor: ink),
                  )
                : wallet.isLedgerMissing
                    ? null
                    : const LavkooBones(
                        child: LavkooBone(width: 190, height: 36)),
          ),
        ),
      ]),
    );
  }
}
