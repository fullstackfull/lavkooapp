import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// The small shops the customer walked through while the app is open, for what they wear and for the way back. It lies in no store of the
/// phone, nobody is told of it, and no price and no order is read from it.
abstract final class SmallShops {
  /// How long after the last look into one the basket still leads back to it.
  static const Duration _onTheWay = Duration(hours: 3);

  static final Map<String, SmallShop> _open = {};
  static String? _last;
  static DateTime? _since;
  static Route<dynamic>? _page;

  /// Told whenever the way back is another one.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  static SmallShop? of(String? slug) => _open[slug];

  /// Where the basket and the checkout lead back to, or null.
  static SmallShop? get wayBack {
    final since = _since;
    final last = _open[_last];
    return since == null ||
            last == null ||
            !last.hasWayBack ||
            DateTime.now().difference(since) > _onTheWay
        ? null
        : last;
  }

  /// What the shop says of the small shop of [slug] now: null once it is closed.
  static void hear(String slug, SmallShop? shop) {
    if (shop != null) {
      _open[slug] = shop;
    } else if (_open.remove(slug) == null) {
      return;
    }
    if (slug == _last) changes.value++;
  }

  /// The customer stands in the small shop of [slug], on [page].
  static void enter(String slug, Route<dynamic>? page) {
    _last = slug;
    _since = DateTime.now();
    _page = page;
    changes.value++;
  }

  /// Takes the way back out of the basket.
  static void leave() {
    _last = _since = null;
    changes.value++;
  }

  static void forget() {
    _open.clear();
    _page = null;
    leave();
  }

  /// Back to the small shop where it still stands under this page, and else to a new page of it.
  static void goBack(BuildContext context, SmallShop shop) {
    final page = _page;
    final pages = Navigator.of(context);
    if (shop.slug == _last &&
        page != null &&
        page.isActive &&
        page.navigator == pages) {
      pages.popUntil((route) => route == page);
    } else {
      RouterHelper.getSmallShopRoute(
          action: RouteAction.push, slug: shop.slug, name: shop.name);
    }
  }
}
