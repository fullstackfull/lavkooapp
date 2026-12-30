import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';

/// WHAT A MAINTENANCE PUSH MAKES THIS APP RE-ASK.
///
/// The backend sends `type: maintenance_mode` for two different facts, and until 2026-12-04 the app could only act on one of them. The
/// handler's existing branch re-reads the shop's config and routes to the PLATFORM maintenance screen when
/// `maintenanceModeData.maintenanceStatus` says the whole platform is down. A single MARKET paused in maintenance does not set that flag,
/// so for the per-market push the branch ran and did nothing: the customer kept browsing a shop that had closed.
///
/// Everything needed to show them was already built and already tested — [StorefrontController.refresh] re-asks the server,
/// `inMaintenance` reads that market's own entry, and the dashboard shows `StorefrontMaintenanceScreen` instead of its content — but
/// `refresh()` had exactly two callers: the storefront switcher, which runs at app START, and the maintenance screen's own poll, which
/// can only take a customer OFF the screen they are already on. So a customer who OPENED the app during a maintenance was told, and a
/// customer whose app was already open when the market was paused was not. That second case is the one the push exists for.
///
/// This is the re-ask, and nothing more. It does not decide what to show: the dashboard watches the controller and swaps the screen when
/// a newer answer arrives, which is behaviour this class must not duplicate.
class PushMarketMaintenance {
  const PushMarketMaintenance._();

  /// The re-ask a maintenance push has to run before the right screen can be shown, or NULL when there is nothing to re-ask.
  ///
  /// It is deliberately NOT an `async` function, for the reason `PushStorefrontTarget.enter` is not: returning null rather than a
  /// completed future means a caller that writes `if (reask != null) await reask;` does not suspend AT ALL in a build with storefronts
  /// off, so the maintenance branch of a build that ships today is reached in the same turn of the event loop it always was.
  ///
  /// Null while storefronts are off — the server is asked nothing per market then, and the platform-wide branch below this call is the
  /// whole of what a dark build does, exactly as before — and null when the controller is not mounted, because a push can arrive before
  /// the app has built the tree that provides it.
  ///
  /// The TYPE of the message is not read here. The caller's own `message.data['type'] == 'maintenance_mode'` branch has already
  /// established it, and checking it again in a second file would be two copies of one rule, which is how the platform's push topics came
  /// to disagree about the case of a market code.
  static Future<void>? reaskTheServer(
    BuildContext? context, {
    bool? enabled,
  }) {
    if (!(enabled ?? StorefrontConfig.enabled)) {
      return null;
    }

    final StorefrontController? controller = _read(context);

    return controller == null ? null : _refresh(controller);
  }

  /// A re-ask that fails must not cost the customer the platform branch that follows it.
  ///
  /// `refresh()` already swallows its own errors and leaves the last stored answer in force, so this is belt and braces for anything it
  /// does not catch. The maintenance branch in the notification helper is NOT inside the helper's `try`, so an exception escaping from
  /// here would skip the platform maintenance routing underneath — which has always worked, and must go on working.
  static Future<void> _refresh(StorefrontController controller) async {
    try {
      await controller.refresh();
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
            '[push] the market state was not re-asked: ${error.runtimeType}');
      }
    }
  }

  static StorefrontController? _read(BuildContext? context) {
    if (context == null) {
      return null;
    }

    try {
      return Provider.of<StorefrontController>(context, listen: false);
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
            '[push] no StorefrontController to re-ask the market with: ${error.runtimeType}');
      }

      return null;
    }
  }
}
