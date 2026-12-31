import 'package:syriapharmacy/features/deep_link/shop_paths.dart';

/// The link the app was opened by. The start screen opens it once the shop is there and nothing stands before it: an update that is
/// required, a shop that is closed, a phone without a connection.
class LaunchLink {
  const LaunchLink._();

  static Uri? _waits;

  /// From the first frame until the start screen knows where to go. A link that comes in the meantime is not opened past it.
  static bool isStarting = false;

  static bool get waits => _waits != null;

  /// Keeps [link] until the start is over. The home page is where the start leads by itself.
  static void hold(Uri link) {
    if (ShopPaths.isClaimed(link) && !ShopPaths.isHome(link)) _waits = link;
  }

  /// What waits to be opened, which waits no longer.
  static Uri? take() {
    final Uri? link = _waits;
    _waits = null;
    return link;
  }
}
