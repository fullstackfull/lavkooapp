import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_question.dart';
import 'package:syriapharmacy/features/setting/screens/settings_screen.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The rows of the settings where the customer reads and changes what they answered about their data. They are there wherever the country
/// has a rule, also one that asks nobody. Offers by push have their row in the sheet of all channels where the shop sells in several countries.
class PrivacySettingsEntries extends StatefulWidget {
  const PrivacySettingsEntries({super.key});

  @override
  State<PrivacySettingsEntries> createState() => _PrivacySettingsEntriesState();
}

class _PrivacySettingsEntriesState extends State<PrivacySettingsEntries> {
  Future<void> _change(Future<void> Function(BuildContext) question) async {
    await question(context);
    // The answer is written down behind the sheet that has just gone.
    await Future<void>.delayed(Duration.zero);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SplashController>();
    final SharedPreferences settings = di.sl<SharedPreferences>();
    final PrivacyConsent consent = PrivacyConsent(settings);
    final PrivacyRule? rule = consent.rule;
    if (rule == null) return const SizedBox.shrink();
    // Where nobody is asked it is the country that decided, until the customer does.
    final bool? unasked = rule.isAsked ? null : rule.startsBeforeTheAnswer;
    final bool? push = MarketingConsentStore(settings)
        .decisionFor(
          market: context.watch<StorefrontController>().current.code,
          channel: MarketingConsent.channelPush,
          purpose: MarketingConsent.purposeBroadcast,
        )
        ?.isGranted;
    String said(bool? answer) => answer == null
        ? ''
        : getTranslated(answer ? 'yes' : 'no', context) ?? '';

    return Column(children: [
      TitleButton(
          icon: Icons.privacy_tip_outlined,
          title: getTranslated('privacy_measuring_entry', context),
          value: said(consent.answer ?? unasked),
          onTap: () => _change(PrivacyQuestion.aboutMeasuring)),
      if (!StorefrontConfig.enabled)
        TitleButton(
            icon: Icons.campaign_outlined,
            title: getTranslated('privacy_push_entry', context),
            value: said(push ?? unasked),
            onTap: () => _change(PrivacyQuestion.aboutOffersByPush)),
    ]);
  }
}
