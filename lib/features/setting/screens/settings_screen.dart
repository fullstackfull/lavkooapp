import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_settings_entries.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/features/marketing_consent/widgets/marketing_consent_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/day_or_night.dart';
import 'package:syriapharmacy/features/setting/widgets/motion_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/select_language_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/setting/widgets/setting_door.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_settings_entry.dart';
import 'package:syriapharmacy/localization/currency_name.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/setting/widgets/select_currency_bottom_sheet_widget.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final splash = Provider.of<SplashController>(context, listen: false)
      ..setFromSetting(true);
    void ask(Widget sheet) => showModalBottomSheet(
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        context: context,
        builder: (_) => sheet);

    final hasMarkets = context.watch<StorefrontController>().canChoose;
    final currency = context.watch<SplashController>().myCurrency;
    final language = AppConstants
        .languages[context.watch<LocalizationController>().languageIndex ?? 0];

    return PopScope(
      onPopInvokedWithResult: (didPop, _) => splash.setFromSetting(false),
      child: LavkooPage(
        title: getTranslated('settings', context)!,
        slivers: [
          SliverList.list(children: [
            const DayOrNight(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SettingDoor(
                          title: getTranslated('choose_language', context)!,
                          value: language.languageName!,
                          picture: LanguageLetter(language, size: 40),
                          onTap: () =>
                              ask(const SelectLanguageBottomSheetWidget())),
                    ),
                    if (hasMarkets) ...const [
                      SizedBox(width: 12),
                      Expanded(child: StorefrontSettingsEntry()),
                    ],
                  ],
                ),
              ),
            ),
            if (context.watch<SplashController>().mayChooseCurrency &&
                (!StorefrontConfig.enabled ||
                    !StorefrontMoney.writesPricesOf(
                        context.watch<StorefrontController>().current,
                        enabled: true)))
              TitleButton(
                  icon: Icons.payments_outlined,
                  title: getTranslated('currency', context),
                  value: currency == null ? '' : currencyName(context, currency),
                  onTap: () => ask(const SelectCurrencyBottomSheetWidget())),
            const MotionSettingsEntry(),
            const MarketingConsentSettingsEntry(),
            const PrivacySettingsEntries(),
          ]),
        ],
      ),
    );
  }
}

/// A row of the settings: what is set, how it stands, and the sheet that changes it.
class TitleButton extends StatelessWidget {
  const TitleButton(
      {super.key,
      required this.icon,
      required this.title,
      required this.onTap,
      this.value});

  final IconData icon;
  final String? title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      LavkooRow(icon: icon, title: title ?? '', value: value, onTap: onTap);
}
