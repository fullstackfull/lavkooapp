import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/widgets/email_of_the_customer.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_pocket.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Money on its way into the wallet: how much is written on the card itself, and under it the ways of paying for it.
class AddFundDialogueWidget extends StatefulWidget {
  const AddFundDialogueWidget({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AddFundDialogueWidget(),
      );

  @override
  State<AddFundDialogueWidget> createState() => _AddFundDialogueWidgetState();
}

class _AddFundDialogueWidgetState extends State<AddFundDialogueWidget> {
  final TextEditingController inputAmountController = TextEditingController();
  String? _fault;
  int _refusals = 0;

  /// What the shop answered for the wallet; null where the market is not asked, and then the list of the config stands.
  PaymentOptions? _told;

  List<PaymentMethods> get _ways =>
      _told?.methods ??
      context.read<SplashController>().configModel?.offeredPaymentMethods ??
      const <PaymentMethods>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chooseTheFirstWay();
      _askHowToPay();
    });
  }

  @override
  void dispose() {
    inputAmountController.dispose();
    super.dispose();
  }

  void _chooseTheFirstWay() {
    if (!mounted) return;
    final checkout = context.read<CheckoutController>();
    final ways = _ways;
    if (checkout.selectedDigitalPaymentMethodName.isEmpty && ways.isNotEmpty) {
      checkout.setDigitalPaymentMethodName(0, ways.first.keyName!);
    }
  }

  /// The choice is kept as a place in the list, so it is looked for by its name in the one the shop answered with.
  Future<void> _askHowToPay() async {
    if (!mounted) return;
    final checkout = context.read<CheckoutController>();
    final told = await checkout.waysOfTheWallet();
    if (!mounted || told == null) return;
    setState(() => _told = told);
    if (told.methods == null) return;
    final name = checkout.selectedDigitalPaymentMethodName;
    final kept = _ways.indexWhere((way) => way.keyName == name);
    final place = kept == -1 && _ways.isNotEmpty ? 0 : kept;
    checkout.setDigitalPaymentMethodName(
        place, place == -1 ? '' : _ways[place].keyName!);
  }

  void _refuse(String key) => setState(() {
        _fault = getTranslated(key, context);
        _refusals++;
      });

  Future<void> _addFund() async {
    final amount = inputAmountController.text.trim();
    final checkout = context.read<CheckoutController>();
    if ((double.tryParse(amount) ?? 0) <= 0) {
      return _refuse('please_input_amount');
    }
    if (checkout.paymentMethodIndex == -1) {
      return _refuse('please_select_any_payment_type');
    }

    if (!checkout.hasTheEmailFor(
        _told?.email, checkout.selectedDigitalPaymentMethodName)) {
      return _refuse(checkout.emailFault!);
    }

    setState(() => _fault = null);
    final navigator = Navigator.of(context);
    final refusal = await context
        .read<WalletController>()
        .addFundToWallet(amount, checkout.selectedDigitalPaymentMethodName);
    if (!mounted) return;
    if (refusal == null) return navigator.pop();
    setState(() {
      _fault = refusal;
      _refusals++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final config = context.watch<SplashController>().configModel;
    final checkout = context.watch<CheckoutController>();

    return LavkooSheet(
      title: getTranslated('add_fund_to_wallet', context),
      trailing: LavkooRoundButton(
          icon: Icons.close_rounded,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onTap: () => Navigator.of(context).pop()),
      action: CustomButton(
          isLoading: context.watch<WalletController>().isConvert,
          buttonText: getTranslated('add_fund', context)!,
          onTap: _addFund),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LavkooShake(
            refusals: _refusals,
            child: WalletPocket(
              card: _AmountCard(
                  amount: inputAmountController,
                  onChanged: () {
                    if (_fault != null) setState(() => _fault = null);
                  }),
              front: _Limits(
                  fault: _fault,
                  least: config?.minimumAddFundAmount,
                  most: config?.maximumAddFundAmount),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: Text(getTranslated('add_money_via_online', context)!,
              style: tajawalHeavy.copyWith(fontSize: 16, color: palette.text)),
        ),
        PaymentChoices(
            online: [..._ways.indexed],
            imagePath: config?.paymentMethodImagePath,
            chosenOnline: checkout.paymentMethodIndex,
            onOnline: checkout.setDigitalPaymentMethodName),
        EmailOfTheCustomer(_told?.email,
            way: checkout.selectedDigitalPaymentMethodName),
      ]),
    );
  }
}

/// The card with the amount as it is being written.
class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.amount, required this.onChanged});

  final TextEditingController amount;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = look.garden.lampCardInk;

    return LavkooPane(
      kind: PaneKind.lamp,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(getTranslated('amount', context)!,
            style: textBold.copyWith(fontSize: 15, height: 1.4, color: ink)),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            Text(PriceConverter.currencySymbolToShow(context) ?? '',
                style: textBold.copyWith(fontSize: 19, color: ink)),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: amount,
                onChanged: (_) => onChanged(),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                ],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                cursorColor: ink,
                style: look.figure(44, color: ink),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  hintText: '0',
                  hintStyle: look.figure(44, color: ink.withValues(alpha: .45)),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Between which amounts the shop takes money, or what is wrong with what was written.
class _Limits extends StatelessWidget {
  const _Limits({required this.fault, required this.least, required this.most});

  final String? fault;
  final double? least;
  final double? most;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    String written(double? amount) => amount == null
        ? '—'
        : inOnePiece(PriceConverter.convertPrice(context, amount));

    return Text(
        fault ??
            getTranslated('min_max_add_fund_amount', context)!
                .replaceAll('{min}', written(least))
                .replaceAll('{max}', written(most)),
        textAlign: TextAlign.center,
        style: (fault == null ? textMedium : textBold).copyWith(
            fontSize: 14,
            height: 1.6,
            color: fault == null
                ? night.garden.secondInk
                : night.garden.sandBright));
  }
}
