import 'package:dio/dio.dart' show RequestOptions;
import 'package:syriapharmacy/helper/route_healper.dart';

/// A small shop as the server tells the app of it, with the products of the shop in it.
const String theSmallShop =
    '${RouterHelper.smallShopScreen}?slug=noura&name=Noura';
const String thePage = '${RouterHelper.identityScreen}?slug=noura&name=Noura';

/// What the server makes of "rose" and strong letters.
const Map<String, dynamic> anOpenOne = {
  'is_open': true,
  'way_back': true,
  'sells_all': false,
  'share_url': 'https://shop.test/influencers/noura/shop',
  'look': {
    'light': {
      'primary': '#8E2F4F',
      'on_primary': '#FFFFFF',
      'accent': '#EBC2CB',
      'on_accent': '#823048',
      'background': '#F6EEF1',
      'surface': '#FDFBFC',
      'surface_alt': '#EFE2E6',
      'text': '#5F1F35',
      'muted_text': '#7E4F60',
      'border': '#E5CFD7',
      'highlight': '#EBC2CB',
      'glass_tint': '#FDFBFC',
    },
    'dark': {
      'primary': '#EBC2CB',
      'on_primary': '#1C0910',
      'accent': '#EBC2CB',
      'on_accent': '#1C0910',
      'background': '#1C0910',
      'surface': '#2D0F19',
      'surface_alt': '#441726',
      'text': '#F3DBE0',
      'muted_text': '#A68F95',
      'border': '#4B2C35',
      'highlight': '#EBC2CB',
      'glass_tint': '#2D0F19',
    },
    'typography': {'heading_weight': '800'},
  },
};

const Map<String, dynamic> _nothing = {
  'total_size': 0,
  'limit': 10,
  'offset': 1,
  'products': <dynamic>[],
  'reviews': <dynamic>[],
};

Map<String, dynamic> aProduct(int id, {String? name}) => {
      'id': id,
      'name': name ?? 'Night oil $id',
      'slug': 'night-oil-$id',
      'added_by': 'admin',
      'user_id': 1,
      'product_type': 'physical',
      'unit_price': 20.0,
      'purchase_price': 0,
      'discount': 0,
      'discount_type': 'flat',
      'current_stock': 10,
      'min_qty': 1,
      'minimum_order_qty': 1,
      'variant_product': 0,
      'attributes': <dynamic>[],
      'reviews_count': 0,
      'rating': <dynamic>[],
      'details': '',
      'multiply_qty': 0,
      'request_status': 1,
      'shipping_cost': 0,
    };

Map<String, dynamic> aLineOfTheBasket(int id, {String? name}) => {
      'id': id,
      'product_id': id,
      'name': name ?? 'Night oil $id',
      'seller': 'admin',
      'thumbnail': 'p.png',
      'seller_id': 1,
      'seller_is': 'admin',
      'image': 'p.png',
      'price': 20.0,
      'quantity': 2,
      'max_quantity': 10,
      'variant': '',
      'discount': 0.0,
      'discount_type': 'amount',
      'tax': 0.0,
      'tax_model': 'exclude',
      'tax_type': 'percent',
      'cart_group_id': 'admin-1',
      'shop_info': 'Lavkoo',
      'shipping_cost': 0,
      'product_type': 'physical',
      'slug': 'night-oil-$id',
      'minimum_order_amount_info': 0,
      'is_product_available': 1,
      'is_checked': 1,
      'applied_tax': 0.0,
      'applied_tax_type': 'percent',
      'shipping_cost_tax': 0.0,
      'product': {
        'id': id,
        'name': name ?? 'Night oil $id',
        'slug': 'night-oil-$id',
        'minimum_order_qty': 1,
        'total_current_stock': 10,
      },
    };

/// What the network answers of it, for `AShopOnTheNetwork`.
Map<String, Object? Function(RequestOptions asked)> aSmallShop(
  Map<String, dynamic>? storefront, {
  bool sellsAll = false,
  int inTheBasket = 1,
}) =>
    {
      '/profiles/noura': (_) => {
            'slug': 'noura',
            'name': 'Noura Salem',
            'initial': 'N',
            'type_label': 'Creator',
            'headline': 'The little that stays beautiful',
            'about': 'A whole month before it is here.',
            'is_verified': true,
            'is_person': true,
            if (storefront != null)
              'storefront': {
                ...storefront,
                if (storefront['is_open'] == true) 'sells_all': sellsAll,
              },
            'lists': [
              {
                'title': 'My evening',
                'intro': 'In this order',
                'products': [
                  {'step': 'First step', 'product': aProduct(1)},
                  {'says': 'I never travel without it', 'product': aProduct(2)},
                ],
              },
              {
                'title': 'Small gifts',
                'products': [
                  {'product': aProduct(3)}
                ],
              },
            ],
          },
      '/noura/goods': (asked) {
        final page = int.parse('${asked.uri.queryParameters['page']}');
        final isNothing = asked.uri.queryParameters['q'] == 'nothing';
        return {
          'total': isNothing ? 0 : 3,
          'page': page,
          'last_page': isNothing ? 1 : 2,
          'products': [
            if (!isNothing)
              if (page == 1) ...[aProduct(11), aProduct(12)] else aProduct(13),
          ],
        };
      },
      for (var id = 1; id <= 13; id++)
        '/products/details/night-oil-$id': (_) => aProduct(id),
      'products': (_) => _nothing,
      '/api/v1/seller': (_) => {'seller': null},
      for (var id = 1; id <= 13; id++) ...{
        '/products/reviews/night-oil-$id': (_) => _nothing,
        '/products/counter/night-oil-$id': (_) =>
            {'order_count': 0, 'wishlist_count': 0},
        '/products/social-share-link/night-oil-$id': (_) => '"link"',
      },
      '/api/v1/cart': (_) =>
          [for (var id = 1; id <= inTheBasket; id++) aLineOfTheBasket(id)],
    };
