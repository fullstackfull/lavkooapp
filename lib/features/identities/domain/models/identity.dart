import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

/// A person or a shop with a page of its own, as the server tells it. What the server does not say is null, and nothing stands in its
/// place.
class Identity {
  const Identity({
    required this.slug,
    required this.name,
    this.initial = '',
    this.typeLabel,
    this.headline,
    this.about,
    this.isVerified = false,
    this.avatar,
    this.cover,
    this.products,
    this.faces = const [],
    this.video,
    this.design = IdentityDesign.influencerPortrait,
    this.shape = 'arch',
    this.ground = 'none',
    this.isCentred = false,
    this.says,
    this.followers,
    this.networks = const [],
    this.showsNetworksOnCard = false,
  });

  final String slug;
  final String name;

  /// The letter that stands where there is no picture.
  final String initial;

  /// What such a person or shop is called here, in the language of the app.
  final String? typeLabel;
  final String? headline;
  final String? about;
  final bool isVerified;
  final String? avatar;
  final String? cover;
  final int? products;

  /// Pictures of a few of the products.
  final List<String> faces;
  final String? video;
  final IdentityDesign design;
  final String shape;
  final String ground;
  final bool isCentred;

  /// What is said about the product it is told beside.
  final String? says;

  /// How many customers follow them, where the shop tells it.
  final int? followers;

  /// Where else they are found.
  final List<IdentityNetwork> networks;
  final bool showsNetworksOnCard;

  String? get portrait => avatar ?? cover;
  String? get scene => cover ?? avatar;

  /// Null for what cannot be opened: without an address or a name there is nothing to show.
  static Identity? fromJson(Object? json) {
    if (json is! Map) return null;
    final slug = _words(json['slug']);
    final name = _words(json['name']);
    if (slug == null || name == null) return null;

    return Identity(
      slug: slug,
      name: name,
      initial: _words(json['initial']) ?? name,
      typeLabel: _words(json['type_label']),
      headline: _words(json['headline']),
      about: _words(json['about']),
      isVerified: json['is_verified'] == true,
      avatar: _address(json['avatar']),
      cover: _address(json['cover']),
      products: int.tryParse('${json['products']}'),
      faces: [
        if (json['faces'] case final List<dynamic> faces)
          ...faces.map(_address).nonNulls,
      ],
      video: _address(json['video']),
      design: IdentityDesign.of(json['card']),
      shape: _words(json['shape']) ?? 'arch',
      ground: _words(json['ground']) ?? 'none',
      isCentred: json['align'] == 'centre',
      says: _words(json['says']),
      followers: int.tryParse('${json['followers']}'),
      networks: [
        if (json['networks'] case final List<dynamic> networks)
          ...networks.map(IdentityNetwork.fromJson).nonNulls,
      ],
      showsNetworksOnCard: json['networks_on_card'] == true,
    );
  }

  static List<Identity> listFrom(Object? json) => [
        if (json is List) ...json.map(fromJson).nonNulls,
      ];
}

/// An account of somebody on a social network.
class IdentityNetwork {
  const IdentityNetwork(
      {required this.network, required this.name, required this.address});

  /// The word the server has for the network.
  final String network;

  /// What the network is called in the language of the app.
  final String name;
  final String address;

  static IdentityNetwork? fromJson(Object? json) {
    if (json is! Map) return null;
    final network = _words(json['network']);
    final address = _address(json['address']);
    return network == null || address == null
        ? null
        : IdentityNetwork(
            network: network,
            name: _words(json['name']) ?? network,
            address: address);
  }
}

/// The designs of a card the panel offers. One this build does not know is drawn as a portrait.
enum IdentityDesign {
  storeLogo('store_logo'),
  influencerPortrait('influencer_portrait'),
  circularStory('circular_story'),
  fullCover('full_cover'),
  luxuryCreator('luxury_creator'),
  minimal('minimal'),
  productShowcase('product_showcase'),
  videoProfile('video_profile'),
  horizontalCompact('horizontal_compact'),
  editorial('editorial'),
  expandable('expandable'),
  featuredCampaign('featured_campaign');

  const IdentityDesign(this.key);

  final String key;

  static IdentityDesign of(Object? key) =>
      values.where((design) => design.key == key).firstOrNull ??
      influencerPortrait;

  /// Whether it is a line that takes the width of a page and not a card among others.
  bool get isWide =>
      this == minimal ||
      this == horizontalCompact ||
      this == productShowcase ||
      this == expandable ||
      this == luxuryCreator ||
      this == featuredCampaign;

  /// How wide it is in a row that is pushed aside, on a page of [page].
  double widthIn(double page) => switch (this) {
        circularStory => 104,
        minimal ||
        horizontalCompact ||
        productShowcase ||
        expandable =>
          _most(page, 320),
        luxuryCreator || featuredCampaign => _most(page, 340),
        _ => 164,
      };

  static double _most(double page, double wanted) =>
      page - 56 < wanted ? page - 56 : wanted;
}

/// A kind of people or shops that has a list of its own.
class IdentityKind {
  const IdentityKind({required this.kind, required this.title});

  /// The word of its address.
  final String kind;
  final String title;

  static IdentityKind? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = _words(json['kind']);
    final title = _words(json['title']);
    return kind == null || title == null
        ? null
        : IdentityKind(kind: kind, title: title);
  }
}

/// One part of the list of a kind.
class IdentityList {
  const IdentityList(
      {required this.title,
      this.text,
      required this.people,
      required this.page,
      required this.lastPage,
      this.isOfFollowed});

  final String title;
  final String? text;

  /// Whether only those this customer follows are in it, or null where that cannot be asked for.
  final bool? isOfFollowed;
  final List<Identity> people;
  final int page;
  final int lastPage;

  static IdentityList? fromJson(Object? json) => json is! Map
      ? null
      : IdentityList(
          title: _words(json['title']) ?? '',
          text: _words(json['text']),
          people: Identity.listFrom(json['profiles']),
          page: int.tryParse('${json['page']}') ?? 1,
          lastPage: int.tryParse('${json['last_page']}') ?? 1,
          isOfFollowed:
              json['followed'] is bool ? json['followed'] as bool : null,
        );
}

/// A list of products of somebody, as a section of a page shows it.
class IdentityProductList {
  const IdentityProductList(
      {required this.title,
      required this.by,
      required this.pictures,
      required this.products});

  final String title;
  final Identity by;
  final List<String> pictures;
  final int products;

  static IdentityProductList? fromJson(Object? json) {
    final title = json is Map ? _words(json['title']) : null;
    final by = json is Map ? Identity.fromJson(json['by']) : null;

    return json is! Map || title == null || by == null
        ? null
        : IdentityProductList(
            title: title,
            by: by,
            pictures: [
              if (json['pictures'] case final List<dynamic> pictures)
                for (final picture in pictures)
                  if (_words(picture) case final address?) address,
            ],
            products: int.tryParse('${json['products']}') ?? 0,
          );
  }

  static List<IdentityProductList> listFrom(Object? json) => [
        if (json is List)
          for (final one in json)
            if (IdentityProductList.fromJson(one) case final list?) list,
      ];
}

/// A product somebody chose, with the step it stands for and what they say about it.
class ChosenProduct {
  const ChosenProduct(
      {required this.product, this.step, this.says, this.beside});

  final Product product;
  final String? step;
  final String? says;

  /// The picture or film they put beside it.
  final BesideAProduct? beside;

  static ChosenProduct? fromJson(Object? json) {
    if (json is! Map || json['product'] is! Map) return null;
    try {
      return ChosenProduct(
        product:
            Product.fromJson(Map<String, dynamic>.from(json['product'] as Map)),
        step: _words(json['step']),
        says: _words(json['says']),
        beside: BesideAProduct.fromJson(json['beside']),
      );
    } catch (_) {
      return null;
    }
  }
}

enum BesideKind { picture, film, link }

/// What somebody shows beside a product: a picture, a film this shop keeps, or a film on YouTube.
class BesideAProduct {
  const BesideAProduct({required this.kind, required this.address});

  final BesideKind kind;
  final String address;

  /// Null for nothing, and for a kind this build does not know.
  static BesideAProduct? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = BesideKind.values.asNameMap()[json['kind']];
    final address = _address(json['address']);
    return kind == null || address == null
        ? null
        : BesideAProduct(kind: kind, address: address);
  }

  /// Where a film on YouTube is watched outside of the app.
  Uri get watchedAt => switch (Uri.parse(address)) {
        final frame when frame.pathSegments.firstOrNull == 'embed' => Uri.https(
            'www.youtube.com', '/watch', {'v': frame.pathSegments.last}),
        final other => other,
      };
}

class ChosenList {
  const ChosenList({required this.title, this.intro, required this.products});

  final String title;
  final String? intro;
  final List<ChosenProduct> products;

  static ChosenList? fromJson(Object? json) {
    if (json is! Map || json['products'] is! List) return null;
    final products =
        (json['products'] as List).map(ChosenProduct.fromJson).nonNulls;
    return products.isEmpty
        ? null
        : ChosenList(
            title: _words(json['title']) ?? '',
            intro: _words(json['intro']),
            products: products.toList(growable: false));
  }
}

/// The page of a person or a shop.
class IdentityPage {
  const IdentityPage(
      {required this.identity,
      required this.lists,
      this.shareUrl,
      this.shopSlug,
      this.smallShop,
      this.isFollowed,
      this.alike = const []});

  final Identity identity;
  final List<ChosenList> lists;

  /// Where the website shows the same page, or null where it may not be sent to anybody.
  final String? shareUrl;

  /// The shop whose goods it leads to.
  final String? shopSlug;

  /// The small shop behind the page, or null while it is closed and from every older server.
  final SmallShop? smallShop;

  /// Whether this customer follows them, or null where nobody can be followed.
  final bool? isFollowed;

  /// Others like them, none from an older server or while the shop does not show them.
  final List<Identity> alike;

  static IdentityPage? fromJson(Object? json) {
    final identity = Identity.fromJson(json);
    if (identity == null) return null;
    json as Map;
    return IdentityPage(
      identity: identity,
      lists: [
        if (json['lists'] case final List<dynamic> lists)
          ...lists.map(ChosenList.fromJson).nonNulls,
      ],
      shareUrl: _address(json['share_url']),
      shopSlug: _words(json['shop_slug']),
      smallShop: SmallShop.fromJson(json['storefront'], of: identity),
      isFollowed: json['follows'] is bool ? json['follows'] as bool : null,
      alike: Identity.listFrom(json['alike']),
    );
  }
}

/// The page of somebody as a shop of its own. It has no prices, no basket and no goods but those of the shop itself.
class SmallShop {
  const SmallShop({
    required this.identity,
    this.hasWayBack = false,
    this.sellsAll = false,
    this.look = const {},
    this.shareUrl,
  });

  final Identity identity;

  /// Whether the basket and the checkout lead back to it.
  final bool hasWayBack;

  /// Whether everything a seller sells stands in it, beside the lists.
  final bool sellsAll;

  /// What it wears otherwise than the app does, in the groups of `Experience`.
  final Map<String, dynamic> look;

  /// Where the website shows the same small shop, or null where it may not be sent to anybody.
  final String? shareUrl;

  String get slug => identity.slug;
  String get name => identity.name;

  static SmallShop? fromJson(Object? json, {required Identity of}) =>
      json is! Map || json['is_open'] != true
          ? null
          : SmallShop(
              identity: of,
              hasWayBack: json['way_back'] == true,
              sellsAll: json['sells_all'] == true,
              look: switch (json['look']) {
                final Map<dynamic, dynamic> look =>
                  Map<String, dynamic>.from(look),
                _ => const {},
              },
              shareUrl: _address(json['share_url']),
            );
}

/// One part of the products of a small shop.
class SmallShopGoods {
  const SmallShopGoods(
      {required this.products,
      required this.total,
      required this.page,
      required this.lastPage});

  final List<Product> products;
  final int total;
  final int page;
  final int lastPage;

  static SmallShopGoods? fromJson(Object? json) =>
      json is! Map || json['products'] is! List
          ? null
          : SmallShopGoods(
              products: [
                for (final one in json['products'] as List)
                  if (ChosenProduct.fromJson({'product': one}) case final read?)
                    read.product,
              ],
              total: int.tryParse('${json['total']}') ?? 0,
              page: int.tryParse('${json['page']}') ?? 1,
              lastPage: int.tryParse('${json['last_page']}') ?? 1,
            );
}

String? _words(Object? said) {
  final words = said is String ? said.trim() : '';
  return words.isEmpty ? null : words;
}

String? _address(Object? said) {
  final address = Uri.tryParse(_words(said) ?? '');
  return address != null &&
          (address.isScheme('https') || address.isScheme('http'))
      ? '$address'
      : null;
}
