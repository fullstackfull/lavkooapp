import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// WHERE THE PERSON SAYS YES OR NO TO MARKETING, for the market they are shopping in and for one channel at a time.
///
/// It looks like the language, currency and country sheets it sits next to in the settings. Each answer is a decision in its own right:
/// saying yes writes one, changing one's mind writes another, and nothing is ever edited — the same shape the backend's
/// `customer_marketing_consents` table keeps, so what is captured here is already what the backend records.
///
/// THE PUSH ANSWER IS ACTED ON AT ONCE. Agreeing puts the device on this market's marketing topic and withdrawing takes it off, through
/// the one subscriber that answers that question, so the person's choice is not a note in a store that nothing reads. The e-mail, SMS and
/// WhatsApp answers are recorded and no more: those senders live on the server, which publishes no route for a customer to record a
/// decision through, so there is nowhere to send them yet. That is one named endpoint missing, not a second scheme.
class MarketingConsentSheet extends StatefulWidget {
  const MarketingConsentSheet({
    super.key,
    required this.preferences,
    required this.topics,
  });

  final SharedPreferences preferences;

  /// The one subscriber that answers which marketing topics this device is on. It is the container's own, not a second one built here:
  /// the push answer has to be acted on by the same object a storefront switch and a sign-out act through, and a sheet that built its
  /// own would be a second copy of that wiring, which is a copy no test can watch.
  final StorefrontTopicSubscriber topics;

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        context: context,
        builder: (_) => MarketingConsentSheet(
          preferences: di.sl(),
          topics: di.sl<StorefrontTopicSubscriber>(),
        ),
      );

  /// The language-file key of each channel's name, in the order they are shown.
  static const Map<String, String> channelNameKeys = <String, String>{
    MarketingConsent.channelEmail: 'marketing_channel_email',
    MarketingConsent.channelSms: 'marketing_channel_sms',
    MarketingConsent.channelWhatsapp: 'marketing_channel_whatsapp',
    MarketingConsent.channelPush: 'marketing_channel_push',
  };

  @override
  State<MarketingConsentSheet> createState() => _MarketingConsentSheetState();
}

class _MarketingConsentSheetState extends State<MarketingConsentSheet> {
  late final MarketingConsentStore _store =
      MarketingConsentStore(widget.preferences);

  String get _market =>
      Provider.of<StorefrontController>(context, listen: false).current.code;

  bool _allows(String channel) => _store.allows(
        market: _market,
        channel: channel,
        purpose: MarketingConsent.purposeBroadcast,
      );

  Future<void> _answer(String channel, bool granted) async {
    // `MarketingConsentAnswer` is the one writer, shared with the boxes the server asks for at registration and on the account page: the
    // device's own store is what decides whether this device is on a market's marketing topic, and two writers with one reader is how a
    // person agrees to push on one screen and stays off the topic anyway.
    //
    // The switch moves as soon as the answer is recorded. The topics follow after: a build with storefronts on asks Firebase to leave half
    // a dozen topics and join one, and a switch that waited for all of that would sit under the finger showing the old answer for as long
    // as the network took.
    await MarketingConsentAnswer.recordAll(
      store: _store,
      topics: widget.topics,
      market: _market,
      byChannel: <String, bool>{channel: granted},
      onRecorded: () {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooSheet(
      title: getTranslated('marketing_consent', context) ?? '',
      note: '${getTranslated('marketing_consent_hint', context) ?? ''} '
          '${StorefrontChooserSheet.nameOf(context, _market)}',
      // The rows are a ListTile each, and a ListTile paints its ink on the nearest Material: without one of their own it would be under
      // the colour of the sheet.
      child: Material(
        type: MaterialType.transparency,
        child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          for (final MapEntry<String, String> channel
              in MarketingConsentSheet.channelNameKeys.entries)
            SwitchListTile(
              key: ValueKey<String>('marketing_consent_${channel.key}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              value: _allows(channel.key),
              activeThumbColor: palette.onPrimary,
              activeTrackColor: palette.primary,
              title: Text(getTranslated(channel.value, context) ?? channel.key,
                  style: textMedium.copyWith(
                      fontSize: 15.5, color: palette.text)),
              onChanged: (bool granted) => _answer(channel.key, granted),
            ),
        ]),
      ),
    );
  }
}
