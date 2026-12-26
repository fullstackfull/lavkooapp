import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The marketing choice, as the shop asks it (A2-13).
///
/// **It draws nothing at all unless the server says to ask.** The block comes from `GET /api/v1/config` and is absent for every shop
/// with the consent gate or the forms switch off, which is every shop today -- so this widget renders `SizedBox.shrink()` and the
/// registration and account screens are exactly what they are now. That is the first thing its test asserts.
///
/// **Nothing is pre-ticked.** A box this app ticked for the customer would record a decision they did not make, which is the one thing a
/// consent store must never hold. At registration every box starts empty; on the account page they start from what the customer HOLDS,
/// which the profile answer says and which the server reads as the held state rather than the last decision.
///
/// The channels, their order and the field names are the server's. This widget shows a row per channel the server listed and knows
/// nothing about which channels exist -- a shop that adds one needs no new build here.
class MarketingConsentBoxes extends StatelessWidget {
  const MarketingConsentBoxes({
    super.key,
    required this.block,
    required this.ticked,
    required this.onChanged,
  });

  /// What the shop asks, or null when it asks nothing -- in which case this widget is empty.
  final MarketingConsentBlock? block;

  /// The channels ticked now. Empty at registration; the held channels on the account page.
  final Set<String> ticked;

  /// Called with the whole new set whenever a box is tapped, so the screen holds one piece of state and this widget holds none.
  final ValueChanged<Set<String>> onChanged;

  /// The label for a channel, by the key the language files carry. A channel this build has no string for is labelled by its own code,
  /// the same choice the seller app made for a market it has no name for: a row a customer can read beats a blank one.
  ///
  /// `getTranslated` answers the KEY ITSELF for a key no language file carries -- and once, in a build with no localisation at all, it
  /// also answers the key -- so the key coming back is how this app learns the string is missing. A row reading
  /// `marketing_consent_carrier_pigeon` would be worse than the bare code, which is why the two are told apart here rather than left to
  /// whoever adds the next channel.
  static String labelFor(String channel, BuildContext context) {
    final String key = 'marketing_consent_$channel';
    final String? translated = getTranslated(key, context);

    return translated == null || translated == key
        ? channel.toUpperCase()
        : translated;
  }

  @override
  Widget build(BuildContext context) {
    final MarketingConsentBlock? asked = block;
    if (asked == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.paddingSizeDefault,
          vertical: Dimensions.paddingSizeExtraSmall),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            getTranslated('marketing_consent_ask', context) ??
                'marketing_consent_ask',
            style: textMedium.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          for (final String channel in asked.channels)
            _ChannelBox(
              channel: channel,
              isTicked: ticked.contains(channel),
              onTap: () => onChanged(_withToggled(channel)),
            ),
        ],
      ),
    );
  }

  Set<String> _withToggled(String channel) {
    final Set<String> next = <String>{...ticked};

    if (!next.remove(channel)) {
      next.add(channel);
    }

    return next;
  }
}

/// One channel's row, drawn the way the terms box beside it is drawn, so the form reads as one form.
class _ChannelBox extends StatelessWidget {
  const _ChannelBox({
    required this.channel,
    required this.isTicked,
    required this.onTap,
  });

  final String channel;
  final bool isTicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: Dimensions.paddingSizeExtraSmall),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 20,
              height: 20,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTicked
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                  border: Border.all(
                    color: isTicked
                        ? Theme.of(context).primaryColor
                        : Theme.of(context).primaryColor.withValues(alpha: .4),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.done_rounded,
                    size: 14,
                    color:
                        isTicked ? BrandColors.onPrimary : Colors.transparent),
              ),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Flexible(
              child: Text(
                MarketingConsentBoxes.labelFor(channel, context),
                style: textRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
