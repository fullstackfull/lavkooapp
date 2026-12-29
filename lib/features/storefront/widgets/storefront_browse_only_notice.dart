import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Tells the customer that the storefront they are on is open for browsing only. It is shown by the cart and the checkout while the
/// storefront may not sell, next to the buttons that are switched off for that reason.
///
/// It says what the SERVER says, when the server has said anything. `GET /api/v1/storefronts` carries a `stop_message` for every market
/// it reports as paused -- the words whoever paused it wrote for its customers, in the language of the request, or a default the server
/// itself supplies when they wrote none -- and that is the only text that can say WHY this market is not selling. The app's own string
/// is a generic sentence that cannot. The maintenance screen has shown the server's message since J-08; this notice did not, which is
/// the gap `d:376` records in its own words: *"no case puts the SERVER's own refusal text on a screen -- what the screens show is the
/// app's own notice out of the language files"*.
///
/// The app's own sentence is still reached, and not only in a dark build: a market the server lists as `active` but not `sellable` is
/// refused by the gate while carrying no `stop_message` at all, because the server attaches those four keys to a PAUSED market only
/// (`StorefrontListing::lifecycleOf`). So the fallback is the answer for "this market may not sell and nobody has said why", not dead code.
///
/// Nothing is trimmed here, and that is a reliance rather than an omission: `currentEntry` is read back out of `StoredStorefronts`, so
/// every message has been through `StorefrontCountry._text`, which trims and answers null for an empty string. A blank card is worse than
/// a generic sentence, so the case is covered -- but it is covered THERE, and
/// `storefront_browse_only_notice_says_what_the_server_says_test.dart` asserts that guarantee rather than assuming it, so a parser that
/// stopped trimming turns a test red instead of emptying this card.
///
/// [enabled] is read before the controller, so an app with storefronts off does not subscribe to `StorefrontController` and therefore
/// cannot fail for want of one above it. It is a parameter, and the shop's own answer where none is given, as `DroppedStorefrontNotice`,
/// `StaleStorefrontChoice` and `StorefrontChoice` are written, because that is what lets one run measure both.
class StorefrontBrowseOnlyNotice extends StatelessWidget {
  const StorefrontBrowseOnlyNotice({
    super.key,
    this.margin = EdgeInsets.zero,
    this.enabled,
  });

  final EdgeInsetsGeometry margin;

  final bool? enabled;

  /// The server's own refusal for the market the customer is on, when it sent one, and the app's own sentence otherwise.
  String _whatToTellThem(BuildContext context) {
    final String ours =
        getTranslated('storefront_browse_only_notice', context) ?? '';

    if (!(enabled ?? StorefrontConfig.enabled)) {
      return ours;
    }

    final String theirs =
        context.watch<StorefrontController>().currentEntry?.stopMessage ?? '';

    return theirs.isNotEmpty ? theirs : ours;
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      kind: PaneKind.stage,
      margin: margin,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      child: Row(children: [
        Icon(Icons.info_outline, size: 24, color: look.night.garden.sandBright),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _whatToTellThem(context),
            style: textMedium.copyWith(
              fontSize: 14.5,
              height: 1.6,
              color: look.night.palette.text,
            ),
          ),
        ),
      ]),
    );
  }
}
