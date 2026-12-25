import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/marketing_consent/widgets/marketing_consent_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/motion_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/select_language_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_settings_entry.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_expanded_app_bar_widget.dart';
import 'package:syriapharmacy/features/setting/widgets/select_currency_bottom_sheet_widget.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Provider.of<SplashController>(context, listen: false).setFromSetting(true);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        Provider.of<SplashController>(context, listen: false)
            .setFromSetting(false);
        return;
      },
      child: CustomExpandedAppBarWidget(
          title: getTranslated('settings', context),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeLarge),
                child: Text(getTranslated('settings', context)!,
                    style: titilliumSemiBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge))),
            Expanded(
                child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.paddingSizeExtraSmall),
              children: [
                TitleButton(
                  image: Images.language,
                  title: getTranslated('choose_language', context),
                  onTap: () => showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    context: context,
                    builder: (_) => const SelectLanguageBottomSheetWidget(),
                  ),
                ),
                if (!StorefrontConfig.enabled ||
                    !StorefrontMoney.writesPricesOf(
                        Provider.of<StorefrontController>(context).current,
                        enabled: true))
                  TitleButton(
                      image: Images.currency,
                      title:
                          '${getTranslated('currency', context)} (${Provider.of<SplashController>(context).myCurrency?.name ?? ''})',
                      onTap: () => showModalBottomSheet(
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          context: context,
                          builder: (_) =>
                              const SelectCurrencyBottomSheetWidget())),
                const StorefrontSettingsEntry(),
                const MarketingConsentSettingsEntry(),
                const MotionSettingsEntry(),
              ],
            )),
          ])),
    );
  }
}

class TitleButton extends StatelessWidget {
  final String image;
  final String? title;
  final Function onTap;
  const TitleButton(
      {super.key,
      required this.image,
      required this.title,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Its own Material: the sheet of the settings is painted, and would hide the ink of a touch behind it.
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: Image.asset(image,
            width: 25,
            height: 25,
            fit: BoxFit.fill,
            color: Theme.of(context).textTheme.bodyMedium?.color),
        title: Text(title!,
            style:
                titilliumRegular.copyWith(fontSize: Dimensions.fontSizeLarge)),
        onTap: onTap as void Function()?,
      ),
    );
  }
}
