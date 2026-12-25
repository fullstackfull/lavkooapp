import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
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
        for (int i =
                0;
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
      child: Column(children: [
        for (final (index, currency) in currencies.indexed)
          if (currency.status != false)
            LavkooChoice(
              title: currency.name!,
              leading: SizedBox(
                width: 34,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(currency.symbol ?? '',
                      style: tajawalHeavy.copyWith(
                          fontSize: 16,
                          color: LavkooLook.of(context).palette.accent)),
                ),
              ),
              isChosen: index == selectedIndex,
              onTap: () => setState(() => selectedIndex = index),
            ),
      ]),
    );
  }
}
