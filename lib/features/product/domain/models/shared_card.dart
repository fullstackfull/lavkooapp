/// One article that several sellers sell. Each of them sells a product of their own, and the card says how many there are, what the reviews
/// of all of them come to, and, on the page of a product, what each of them asks for it.
class SharedCard {
  const SharedCard({
    required this.sellers,
    this.rating = 0,
    this.reviews = 0,
    this.order = const [],
    this.offers = const [],
  });

  final int sellers;

  /// The average over the reviews of every seller's product.
  final double rating;
  final int reviews;

  /// What decides which offer stands first, after whether it can be bought now.
  final List<String> order;

  /// The first of them first.
  final List<SellersOffer> offers;

  /// Null for a product that stands alone, and from a server that does not know of cards.
  static SharedCard? of(Object? told) {
    if (told is! Map) return null;
    final sellers = _number(told['sellers']).toInt();
    if (sellers < 2) return null;

    return SharedCard(
      sellers: sellers,
      rating: _number(told['rating']),
      reviews: _number(told['reviews']).toInt(),
      order: [
        for (final what in told['order'] is List ? told['order'] : const [])
          '$what'
      ],
      offers: [
        for (final offer in told['offers'] is List ? told['offers'] : const [])
          if (offer is Map && offer['slug'] != null) SellersOffer._of(offer)
      ],
    );
  }

  static double _number(Object? told) => double.tryParse('$told') ?? 0;
}

/// What one seller asks for the article. The money is the shop's own, as every price it sends.
class SellersOffer {
  const SellersOffer({
    required this.productId,
    required this.slug,
    required this.seller,
    required this.price,
    this.delivery = 0,
    this.rating = 0,
    this.reviews = 0,
    this.isThis = false,
    this.isThere = true,
    this.canBeBought = true,
    this.kinds = const {},
  });

  factory SellersOffer._of(Map told) {
    final seller = told['seller'] is Map ? told['seller'] as Map : const {};

    return SellersOffer(
      productId: SharedCard._number(told['product_id']).toInt(),
      slug: '${told['slug']}',
      seller: '${seller['name'] ?? ''}',
      rating: SharedCard._number(seller['rating']),
      reviews: SharedCard._number(seller['reviews']).toInt(),
      price: SharedCard._number(told['price']),
      delivery: SharedCard._number(told['delivery']),
      isThis: told['is_this'] == true,
      isThere: told['in_stock'] != false,
      canBeBought: told['can_be_bought'] != false,
      kinds: {
        for (final kind
            in told['variants'] is List ? told['variants'] : const [])
          if (kind is Map)
            '${kind['of_this']}'.replaceAll(' ', ''): (
              name: '${kind['type']}',
              price: SharedCard._number(kind['price']),
              isThere: kind['in_stock'] != false,
            )
      },
    );
  }

  final int productId;
  final String slug;
  final String seller;
  final double price;
  final double delivery;

  /// Of the seller, over everything they sell.
  final double rating;
  final int reviews;

  /// Whether it is the one whose page is open.
  final bool isThis;
  final bool isThere;

  /// Not so where it is sold out or the shop of the seller is closed.
  final bool canBeBought;

  /// What each kind of the product on the page is called here and costs, by the name it has on the page.
  final Map<String, ({String name, double price, bool isThere})> kinds;
}
