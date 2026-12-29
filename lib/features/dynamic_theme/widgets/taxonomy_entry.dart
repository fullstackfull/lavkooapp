/// One category, brand or shop as the server lists them, reduced to what a way into it needs.
class TaxonomyEntry {
  const TaxonomyEntry({
    required this.name,
    this.id,
    this.slug,
    this.image,
    this.rating,
    this.productCount,
    this.cover,
    this.reviewCount,
    this.official = false,
    this.closed = false,
    this.shopId,
    this.place,
    this.isInner = false,
  });

  final int? id;

  /// The shop's own number, where the row is of its seller.
  final int? shopId;

  /// The number its shop gave it among the categories, the lowest first.
  final int? place;

  /// Whether it stands inside another category, and is shown only where it was picked.
  final bool isInner;
  final String? slug;
  final String name;
  final String? image;

  /// What a buyer weighs before entering a store — carried only by the sellers endpoint.
  final double? rating;
  final int? productCount;

  /// The shop's own storefront banner, if the merchant uploaded one. Never the
  /// logo stretched wide: with no cover the card draws a stage instead.
  final String? cover;

  /// How many shoppers actually rated the store. A rating with no reviews behind
  /// it is not shown at all.
  final int? reviewCount;

  /// The platform's own store — an explicit `author_type`, not an inference.
  final bool official;

  /// Closed for a holiday or by the merchant: worth saying before a tap.
  final bool closed;

  /// Entries out of whatever the endpoint returned.
  ///
  /// The three endpoints do not agree on a wrapper — categories and brands answer with a bare
  /// list, sellers with an object — and none of them may be allowed to throw here. Everything
  /// that is not a usable row is dropped rather than raised.
  static List<TaxonomyEntry> listFrom(dynamic data) {
    try {
      final raw = switch (data) {
        List<dynamic> items => items,
        {'data': final List<dynamic> items} => items,
        {'sellers': final List<dynamic> items} => items,
        {'categories': final List<dynamic> items} => items,
        {'brands': final List<dynamic> items} => items,
        _ => const <dynamic>[],
      };

      return raw.whereType<Map>().expand(_withInner).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  /// [json] and the categories inside it, which a merchant may have picked as well.
  static Iterable<TaxonomyEntry> _withInner(Map<dynamic, dynamic> json,
      [bool isInner = false]) sync* {
    if (_of(json, isInner: isInner) case final entry?) yield entry;
    if (json['childes'] case final List<dynamic> inner) {
      for (final child in inner.whereType<Map>()) {
        yield* _withInner(child, true);
      }
    }
  }

  /// What [json] tells, or nothing where it has no name.
  static TaxonomyEntry? _of(Map<dynamic, dynamic> json,
      {required bool isInner}) {
    // Shops carry their display name under `name` on the shop object, brands and categories
    // directly. Reading both keeps one parser serving all three.
    final shop = json['shop'];
    final source = shop is Map ? shop : json;
    final name = _text(source['name'] ?? json['name']);
    if (name == null) return null;

    return TaxonomyEntry(
      id: int.tryParse('${json['id'] ?? source['id'] ?? ''}'),
      shopId: shop is Map ? int.tryParse('${shop['id'] ?? ''}') : null,
      place: int.tryParse('${json['priority'] ?? ''}'),
      isInner: isInner,
      rating: double.tryParse('${json['average_rating'] ?? ''}'),
      productCount: int.tryParse('${json['product_count'] ?? ''}'),
      reviewCount: int.tryParse('${json['review_count'] ?? ''}'),
      official: '${source['author_type'] ?? ''}' == 'admin',
      closed: const {'1', 'true'}.contains(
              '${json['temporary_close'] ?? source['temporary_close'] ?? ''}') ||
          '${json['is_vacation_mode_now'] ?? ''}' == 'true' ||
          '${source['vacation_status'] ?? ''}' == 'true',
      cover: _text(
        source['banner_full_url']?['path'] ??
            source['offer_banner_full_url']?['path'] ??
            source['bottom_banner_full_url']?['path'],
      ),
      slug: _text(json['slug'] ?? source['slug']),
      name: name,
      // The merchant's phone image first, wherever this row came from — a shop, a brand or a
      // category. The server falls back to the web image inside each `mobile_*` key, so reading
      // them first is not a risk: an entry with no mobile image still arrives with a picture.
      image: _text(
        source['mobile_image_full_url']?['path'] ??
            json['mobile_image_full_url']?['path'] ??
            source['mobile_icon_full_url']?['path'] ??
            json['mobile_icon_full_url']?['path'] ??
            source['image_full_url']?['path'] ??
            json['image_full_url']?['path'] ??
            source['icon_full_url']?['path'] ??
            json['icon_full_url']?['path'] ??
            source['image'] ??
            json['image'],
      ),
    );
  }

  static String? _text(dynamic value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty || text == 'null' ? null : text;
  }
}

/// What a press on an entry does.
typedef OpenEntry = void Function(TaxonomyEntry entry);
