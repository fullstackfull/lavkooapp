import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/theme_toggle.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/features/marketing_consent/widgets/marketing_consent_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/motion_settings_entry.dart';
import 'package:syriapharmacy/features/setting/widgets/select_language_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_settings_entry.dart';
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

    return PopScope(
      onPopInvokedWithResult: (didPop, _) => splash.setFromSetting(false),
      child: LavkooPage(
        title: getTranslated('settings', context)!,
        slivers: [
          SliverToBoxAdapter(
            child: LavkooPanel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(children: [
                TitleButton(
                    icon: Icons.translate_rounded,
                    title: getTranslated('choose_language', context),
                    value: AppConstants
                        .languages[context
                                .watch<LocalizationController>()
                                .languageIndex ??
                            0]
                        .languageName,
                    onTap: () => ask(const SelectLanguageBottomSheetWidget())),
                const StorefrontSettingsEntry(),
                if (!StorefrontConfig.enabled ||
                    !StorefrontMoney.writesPricesOf(
                        Provider.of<StorefrontController>(context).current,
                        enabled: true))
                  TitleButton(
                      icon: Icons.payments_outlined,
                      title:
                          '${getTranslated('currency', context)} (${Provider.of<SplashController>(context).myCurrency?.name ?? ''})',
                      onTap: () =>
                          ask(const SelectCurrencyBottomSheetWidget())),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: LavkooPanel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                ThemeToggle(
                  builder: (isDark, toggle) => MergeSemantics(
                    child: LavkooRow(
                      icon: Icons.dark_mode_outlined,
                      title: getTranslated('dark_mode', context)!,
                      onTap: toggle,
                      trailing: Switch.adaptive(
                          value: isDark, onChanged: (_) => toggle()),
                    ),
                  ),
                ),
                const MotionSettingsEntry(),
                const MarketingConsentSettingsEntry(),
              ]),
            ),
          ),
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
