import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Tells the customer, ONCE, that the shop has closed the market they had chosen, and which market they are shopping in now (I2-10.6).
///
/// `StaleStorefrontChoice` has forgotten a stored choice the server stopped listing since round 10, and `StorefrontController` has held
/// the dropped market in [StorefrontController.droppedStorefront] "for a screen to tell the customer once" -- and until 2026-12-04 there
/// was no such screen, in `lib/` or in `test/`. So the customer was moved to another market silently: a different catalogue, different
/// prices, a different currency and an empty cart, with no word about any of it. This is that screen.
///
/// It renders [child] unchanged and draws nothing of its own, so it can be put where the customer will actually be when they are told --
/// the dashboard -- rather than where the move is made, which is the splash screen, a route that is replaced a moment later.
///
/// Why a dialog and not a snackbar: this is not a transient confirmation of something the customer did. They did not ask to be moved, and
/// what changed is what they will buy and what they will pay with. The app's one-time consequential notices are dialogs
/// (`deep_link_other_market_*`), and only a dialog can be acknowledged -- which is what [StorefrontController.acknowledgeTheDroppedStorefront]
/// expects and why the drop is cleared when the dialog closes, however it closes.
///
/// It is inert while storefronts ship dark, and inert in the stronger sense that it does not even LOOK: [enabled] is read before the
/// controller, so a build with storefronts off does not subscribe to `StorefrontController` and therefore cannot fail for want of one
/// above it. The dashboard guards its own maintenance read the same way. The flag is a parameter, defaulting to the build's, because that
/// is how the rest of this feature is written (`StaleStorefrontChoice`, `StorefrontChoice`) and because it is what lets one run measure
/// both builds.
///
/// One case it does not cover, deliberately: a customer moved to a market that is ITSELF in maintenance sees the maintenance screen, which
/// the dashboard returns before this widget is built, and the drop is in memory only -- so that customer is never told. Telling them over
/// a maintenance screen would be worse, and the market they were moved to being closed too is the rarer trouble.
class DroppedStorefrontNotice extends StatefulWidget {
  const DroppedStorefrontNotice({
    super.key,
    required this.child,
    this.enabled = StorefrontConfig.enabled,
  });

  final Widget child;

  final bool enabled;

  @override
  State<DroppedStorefrontNotice> createState() =>
      _DroppedStorefrontNoticeState();
}

class _DroppedStorefrontNoticeState extends State<DroppedStorefrontNotice> {
  bool _telling = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final StorefrontController controller =
        context.watch<StorefrontController>();
    final StorefrontCountry? dropped = controller.droppedStorefront;

    if (dropped != null && !_telling) {
      _telling = true;
      // Read before the dialog, because acknowledging the drop is what clears it: `storefrontTheyMovedTo` answers null from then on. The
      // fallback is what `StorefrontConfig.resolve()` itself answers with no list, so the sentence always names a market.
      final StorefrontCountry movedTo =
          controller.storefrontTheyMovedTo ?? StorefrontCountry.defaultCountry;

      // After this frame, not during it: a dialog cannot be opened while the tree that would hold it is still being built.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _tellThem(dropped, movedTo));
    }

    return widget.child;
  }

  Future<void> _tellThem(
      StorefrontCountry dropped, StorefrontCountry movedTo) async {
    if (!mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(
            getTranslated('storefront_dropped_title', dialogContext) ?? ''),
        content: Text(
            (getTranslated('storefront_dropped_body', dialogContext) ?? '')
                .replaceAll('{closed}',
                    StorefrontChooserSheet.nameOf(dialogContext, dropped.code))
                .replaceAll(
                    '{open}',
                    StorefrontChooserSheet.nameOf(
                        dialogContext, movedTo.code))),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(getTranslated('ok', dialogContext) ?? ''),
          ),
        ],
      ),
    );

    if (!mounted) {
      return;
    }

    // Whether they pressed the button or tapped the barrier away, they have seen it, and a notice shown twice is a notice that does not
    // mean anything. The controller's own guard makes a second call a no-op.
    context.read<StorefrontController>().acknowledgeTheDroppedStorefront();
    _telling = false;
  }
}
