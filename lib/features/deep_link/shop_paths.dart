import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';

/// The pages of the shop's website the app has a page of its own for, by the first part of their path. `AndroidManifest.xml` claims the
/// same, and `test/a_link_of_the_shop_opens_its_page_test.dart` holds the two together.
class ShopPaths {
  const ShopPaths._();

  /// How the paths begin.
  static const List<String> claimed = <String>[
    '/track-order',
    '/referral-login',
    '/product/',
    '/vendor-shop/',
    '/brand/',
    '/products',
    '/go/',
    '/category/',
    '/categories',
    '/brands',
    '/vendors',
    '/flash-deals/',
    '/featured-deal-products',
    '/clearance-sale-products',
    '/featured-products',
    '/latest-products',
    '/best-selling-products',
    '/top-rated-products',
    '/discounted-products',
    '/searched-products',
    '/shop-cart',
    '/cart/recover/',
    '/p/',
    '/business-page/',
  ];

  /// The lists of the website that are a list of the app, by the name the server gives them.
  static const Map<String, String> _collections = <String, String>{
    'featured-products': 'featured',
    'latest-products': 'latest',
    'best-selling-products': 'best_selling',
    'top-rated-products': 'top_rated',
    'discounted-products': 'discounted',
    'clearance-sale-products': 'clearance',
    'featured-deal-products': 'featured_deal',
    'products': 'all',
    'categories': 'all_categories',
    'brands': 'all_brands',
    'vendors': 'all_vendors',
  };

  /// `/products?data_from=…`, the older spelling of the same lists.
  static const Map<String, String> _listedFrom = <String, String>{
    'featured': 'featured',
    'latest': 'latest',
    'best-selling': 'best_selling',
    'top-rated': 'top_rated',
    'discounted_products': 'discounted',
  };

  static List<String> _partsOf(Uri link) =>
      link.pathSegments.where((part) => part.isNotEmpty).toList();

  static bool _isMarket(String part) => part.length == 2;

  static bool _begins(List<String> parts) {
    final String path = '/${parts.join('/')}';

    return parts.isEmpty || claimed.any((begin) => path.startsWith(begin));
  }

  /// Whether the phone gives [link] to this app rather than to the browser. Handed back to the phone it would come here again.
  static bool isClaimed(Uri link) {
    final List<String> parts = _partsOf(link);

    return _begins(parts) ||
        (_isMarket(parts.first) && _begins(parts.sublist(1)));
  }

  /// The home page, which an invitation is not.
  static bool isHome(Uri link) =>
      _partsOf(link).isEmpty &&
      (link.queryParameters['referral_code'] ?? '').isEmpty;

  /// Whether [link] is a page under the path of a market, which the server alone can tell from a page of the shop.
  static bool isOfAMarket(Uri link) {
    final List<String> parts = _partsOf(link);

    return parts.length > 1 && _isMarket(parts.first) && isClaimed(link);
  }

  /// The path of [link] with what it asks for, without the shop it was asked of.
  static String within(Uri link) {
    final String path = link.path.isEmpty ? '/' : link.path;

    return link.hasQuery ? '$path?${link.query}' : path;
  }

  /// The slug of a page the shop wrote: its terms, its story.
  static String? shopPageOf(Uri link) => _tailOf(link, 'business-page');

  static String? _tailOf(Uri link, String head) {
    final List<String> parts = _partsOf(link);
    final int at = parts.indexOf(head);

    return at >= 0 && at < 2 && at + 1 < parts.length ? parts[at + 1] : null;
  }

  /// What the address says by itself, in the words of the theme. Null where only the shop knows: a category or a brand is a name here and a
  /// number in the app.
  static ThemeAction? actionOf(Uri link) {
    final List<String> parts = _partsOf(link);
    if (parts.length > 1 && _isMarket(parts.first)) parts.removeAt(0);
    if (parts.isEmpty) return null;

    final Map<String, String> asked = link.queryParameters;
    final String url = link.toString();
    final String words = (asked['name'] ?? asked['search'] ?? '').trim();
    final String head = parts.first;

    if (head == 'searched-products' || (head == 'products' && words != '')) {
      return ThemeAction(type: 'search', query: words, url: url);
    }
    if (head == 'products') {
      for (final String filter in const <String>['category', 'brand']) {
        final int? id = int.tryParse(asked['${filter}_id'] ?? '');
        if (id != null) return ThemeAction(type: filter, id: id, url: url);
      }
      return ThemeAction(
          type: 'collection',
          collection: _listedFrom[asked['data_from']] ?? 'all',
          url: url);
    }
    if (head == 'shop-cart') return ThemeAction(type: 'cart', url: url);
    if (head == 'p' && parts.length > 1) {
      return ThemeAction(type: 'page', slug: parts[1], url: url);
    }
    if (head == 'vendor-shop' && parts.length > 1) {
      return ThemeAction(type: 'vendor', slug: parts[1], url: url);
    }
    if (head == 'flash-deals' && parts.length > 1) {
      return ThemeAction(
          type: 'campaign', id: int.tryParse(parts[1]), url: url);
    }

    return switch (_collections[head]) {
      final String list =>
        ThemeAction(type: 'collection', collection: list, url: url),
      null => null,
    };
  }
}
