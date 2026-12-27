import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_balance.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/widgets/add_fund_dialogue_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';

class WalletCardWidget extends StatelessWidget {
  const WalletCardWidget(
      {super.key,
      required this.tooltipController,
      required this.focusNode,
      required this.inputAmountController});

  final JustTheController tooltipController;
  final FocusNode focusNode;
  final TextEditingController inputAmountController;

  @override
  Widget build(BuildContext context) {
    final canAdd = canAddFundToWallet(context);

    return Consumer<WalletController>(
      builder: (context, wallet, _) => LavkooBalance(
        label: getTranslated('wallet_amount', context)!,
        // A balance that is not known yet is no zero.
        amount: wallet.walletTransactionModel == null
            ? '—'
            : PriceConverter.convertPrice(context,
                wallet.walletTransactionModel?.totalWalletBalance ?? 0),
        corner: canAdd
            ? JustTheTooltip(
                backgroundColor: Colors.black87,
                controller: tooltipController,
                preferredDirection: AxisDirection.down,
                tailLength: 10,
                tailBaseWidth: 20,
                content: Container(
                  width: MediaQuery.sizeOf(context).width * .57,
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: Text(
                      getTranslated(
                          'if_you_want_to_add_fund_to_your_wallet_then_click_add_fund_button',
                          context)!,
                      style: textRegular.copyWith(color: Colors.white)),
                ),
                child: IconButton(
                  tooltip: getTranslated('how_it_works', context),
                  onPressed: () => tooltipController.showTooltip(),
                  icon: Icon(Icons.info_outline_rounded,
                      color: BrandColors.onPrimary),
                ),
              )
            : null,
        action: canAdd ? getTranslated('add_fund', context) : null,
        onAction: () => showDialog(
          context: context,
          builder: (_) => AddFundDialogueWidget(
              focusNode: focusNode,
              inputAmountController: inputAmountController),
        ),
      ),
    );
  }

  bool canAddFundToWallet(BuildContext context) {
    return Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.addFundsToWallet ==
            1 &&
        (Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.digitalPayment ??
            false) &&
        (Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.offeredPaymentMethods
                ?.isNotEmpty ??
            false);
  }
}
