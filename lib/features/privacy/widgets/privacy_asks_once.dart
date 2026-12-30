import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/privacy/widgets/privacy_question.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';

/// Asks the customer who has arrived in the shop what the rule of the country wants to be asked and has no answer yet: first about
/// measuring and advertising, then about offers by push. Each once in a run of the app, and never again once answered.
class PrivacyAsksOnce extends StatefulWidget {
  const PrivacyAsksOnce({super.key, required this.child});

  final Widget child;

  /// In this run of the app.
  @visibleForTesting
  static bool hasAsked = false;

  @override
  State<PrivacyAsksOnce> createState() => _PrivacyAsksOnceState();
}

class _PrivacyAsksOnceState extends State<PrivacyAsksOnce> {
  PrivacyConsent get _consent => PrivacyConsent(di.sl<SharedPreferences>());

  /// Whether the shop asks about push and this customer has said neither yes nor no.
  bool get _isPushToBeAsked =>
      _consent.rule != null &&
      (context
              .read<SplashController>()
              .configModel
              ?.marketingConsent
              ?.channels
              .contains(MarketingConsent.channelPush) ??
          false) &&
      MarketingConsentStore(di.sl<SharedPreferences>()).decisionFor(
            market: context.read<StorefrontController>().current.code,
            channel: MarketingConsent.channelPush,
            purpose: MarketingConsent.purposeBroadcast,
          ) ==
          null;

  Future<void> _ask() async {
    if (!mounted || PrivacyAsksOnce.hasAsked) return;
    // Another page lies over this one, or another sheet: it is asked for when the customer is back.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final bool isMeasuringToBeAsked = _consent.isToBeAsked;
    if (!isMeasuringToBeAsked && !_isPushToBeAsked) return;

    PrivacyAsksOnce.hasAsked = true;
    if (isMeasuringToBeAsked) await PrivacyQuestion.aboutMeasuring(context);
    if (mounted && _isPushToBeAsked) {
      await PrivacyQuestion.aboutOffersByPush(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The config brings the rule, and brings it again after a change of the country. A page that is left tells its route.
    context.watch<SplashController>();
    ModalRoute.isCurrentOf(context);
    if (!PrivacyAsksOnce.hasAsked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    }

    return widget.child;
  }
}
