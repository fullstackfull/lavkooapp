import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/currency_name.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';

class SelectCurrencyBottomSheetWidget extends StatefulWidget {
  const SelectCurrencyBottomSheetWidget({super.key});

  @override
  State<SelectCurrencyBottomSheetWidget> createState() =>
      _SelectCurrencyBottomSheetWidgetState();
}

class _SelectCurrencyBottomSheetWidgetState
    extends State<SelectCurrencyBottomSheetWidget> {
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    final splashProvider =
        Provider.of<SplashController>(context, listen: false);
    selectedIndex = splashProvider.currencyIndex ?? 0;

    if (splashProvider.configModel?.currencyList != null &&
        splashProvider.configModel!.currencyList!.isNotEmpty) {
      if (selectedIndex >= splashProvider.configModel!.currencyList!.length ||
          splashProvider.configModel!.currencyList![selectedIndex].status ==
              false) {
        for (int i = 0;
            i < splashProvider.configModel!.currencyList!.length;
            i++) {
          if (splashProvider.configModel!.currencyList![i].status != false) {
            selectedIndex = i;
            break;
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencies =
        context.watch<SplashController>().configModel?.currencyList ?? [];

    return LavkooSheet(
      title: getTranslated('select_currency', context),
      note: getTranslated('choose_your_currency_to_proceed', context),
      action: CustomButton(
          buttonText: '${getTranslated('select', context)}',
          onTap: () {
            context.read<SplashController>().setCurrency(selectedIndex);
            Navigator.pop(context);
          }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 16,
          children: [
            for (final (index, currency) in currencies.indexed)
              if (currency.status != false)
                _Coin(
                  sign: currency.symbol ?? '',
                  name: currencyName(context, currency),
                  isChosen: index == selectedIndex,
                  onTap: () => setState(() => selectedIndex = index),
                ),
          ],
        ),
      ),
    );
  }
}

/// A currency by the sign it is written with.
class _Coin extends StatelessWidget {
  const _Coin(
      {required this.sign,
      required this.name,
      required this.isChosen,
      required this.onTap});

  final String sign;
  final String name;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!isChosen) LavkooTouch.selection();
          onTap();
        },
        child: SizedBox(
          width: 104,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LavkooRoundPlate(
              size: 72,
              isLit: isChosen,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(sign,
                      style: tajawalBlack.copyWith(
                          fontSize: 26,
                          height: 1.2,
                          color: isChosen
                              ? look.garden.lampInk
                              : look.garden.sandText)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(name,
                textAlign: TextAlign.center,
                style: (isChosen ? textBold : textMedium).copyWith(
                    fontSize: 14, height: 1.35, color: look.palette.text)),
          ]),
        ),
      ),
    );
  }
}
