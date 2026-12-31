import 'dart:convert';
import 'dart:io';

/// Sections as the server sends them, put together from what the server publishes of each type.

/// What the server publishes of every type of section, of every thing in one, and of every setting.
final Map<String, dynamic> components = (json.decode(
        File('test/fixtures/experience_contract.json').readAsStringSync())
    as Map<String, dynamic>)['components'] as Map<String, dynamic>;

typedef Fields = Map<String, dynamic>;

/// PHP writes a type that has no settings of its own as an empty list.
Fields settingsOf(String type) =>
    switch (components['sections'][type]['settings']) {
      final Fields settings => settings,
      _ => const {},
    };
List<String> blocksOf(String type) =>
    (components['sections'][type]['blocks'] as List).cast<String>();
Fields settingsOfBlock(String type) => components['blocks'][type];
Fields get settingsOfEverySection => components['every_section'];

/// The things in a section whose pictures and words the server also sends as cards.
const Set<String> _cards = {'slide', 'banner', 'split', 'mosaic_tile'};

const Map<String, dynamic> _toAProduct = {
  'type': 'product',
  'id': 3,
  'slug': 'serum',
  'url': 'https://shop.test/product/serum',
};

/// Something a merchant may have put under [key], or null where the shop is as it comes.
dynamic written(String key, Fields field) => switch (field['type']) {
      'text' || 'textarea' => switch (key) {
          'cutoff' => '23:59',
          'value' => '1200',
          'phone' => '+966500000000',
          'hours' => '9 - 22',
          'suffix' => '+',
          'detail' => 'Two more words',
          _ => 'The $key',
        },
      'richtext' => '<p>Written <strong>with care</strong>.</p>',
      'link' => '/product/serum',
      'image' => key == 'image_3' ? null : 'https://pictures.test/$key.png',
      'video' => null,
      'number' => switch (key) {
          'min' => 10,
          'max' => 50,
          _ => field['default']
        },
      'focal' => key == 'point' ? '30,40' : null,
      'datetime' =>
        DateTime.now().add(const Duration(days: 2, hours: 3)).toIso8601String(),
      _ => field['default'],
    };

const Map<String, dynamic> _products = {
  'kind': 'api',
  'endpoint': '/api/v1/products/by-ids',
  'params': {'limit': 10, 'offset': 1},
};

const Map<String, Map<String, dynamic>> _sources = {
  'product_slider': _products,
  'featured_product': _products,
  'category_showcase': _products,
  'brand_showcase': _products,
  'featured_deal': _products,
  'clearance_sale': _products,
  'shop_the_look': _products,
  'routine': _products,
  'bundle': _products,
  'editorial_collection': _products,
  'compare_products': _products,
  'vendor_showcase': _products,
  'identity_feature': _products,
  'recently_viewed': {
    'kind': 'device',
    'endpoint': '/api/v1/products/by-ids',
    'params': {'guest_id': 1},
  },
  'newsletter': {
    'kind': 'form',
    'endpoint': '/api/v1/newsletter',
    'params': <String, dynamic>{},
  },
  'flash_deal': {
    'kind': 'api',
    'endpoint': '/api/v1/flash-deals/products/1',
    'params': <String, dynamic>{},
    'deal_ends_at': '2040-01-01T00:00:00+03:00',
  },
  'deal_of_the_day': {
    'kind': 'api',
    'endpoint': '/api/v1/dealsoftheday/deal-of-the-day',
    'params': <String, dynamic>{},
    'deal_ends_at': '2040-01-01T00:00:00+03:00',
  },
  'category_grid': {'kind': 'api', 'endpoint': '/api/v1/categories'},
  'brand_slider': {'kind': 'api', 'endpoint': '/api/v1/brands'},
  'brand_directory': {'kind': 'api', 'endpoint': '/api/v1/brands'},
  'vendor_slider': {'kind': 'api', 'endpoint': '/api/v1/seller/list/all'},
  'coupon_strip': {'kind': 'api', 'endpoint': '/api/v1/coupon/list'},
  'product_tabs': {
    'kind': 'api',
    'tabs': [_products, _products],
  },
};

/// What the server finds in the shop for a section.
const Map<String, dynamic> _brand = {
  'id': 5,
  'name': 'Lavkoo Care',
  'slug': 'lavkoo-care',
  'image': 'https://pictures.test/brand.png',
};
const Map<String, dynamic> _person = {
  'slug': 'noura',
  'name': 'Noura Al Salem',
  'initial': 'N',
  'type_label': 'Creator',
  'headline': 'The little that stays beautiful',
  'is_person': true,
  'products': 3,
  'card': 'influencer_portrait',
  'shape': 'arch',
  'ground': 'surface',
  'align': 'centre',
};
final Map<String, Map<String, dynamic>> _found = {
  'identity_rail': {
    'people': [
      for (var at = 1; at <= 3; at++)
        {..._person, 'slug': 'person-$at', 'name': 'Person $at'},
    ],
    'people_kind': {'kind': 'creators', 'title': 'Creators'},
  },
  'identity_feature': {
    'people': [_person],
  },
  'social_links': {
    'accounts': [
      {'name': 'instagram', 'link': 'https://www.instagram.com/lavkoo'},
      {'name': 'our-blog', 'link': 'https://blog.test'},
    ],
  },
  'brand_story': {'brand': _brand},
  'vendor_showcase': {
    'shop': {
      'id': 4,
      'seller_id': 7,
      'name': 'House of Oud',
      'slug': 'house-of-oud',
      'image_full_url': {
        'key': 'logo.png',
        'path': 'https://pictures.test/shop.png',
        'status': 200,
      },
      'banner_full_url': {
        'key': 'cover.png',
        'path': 'https://pictures.test/cover.png',
        'status': 200,
      },
      'average_rating': 4.6,
      'review_count': 31,
      'products_count': 12,
      'temporary_close': 0,
      'vacation_status': 0,
    },
  },
  'blog_posts': {
    'posts': [
      for (final (at, name) in ['A morning', 'An evening', 'A week'].indexed)
        {
          'title': '$name routine',
          'image': 'https://pictures.test/post$at.png',
          'published_at': '2026-0${at + 1}-14T09:00:00+03:00',
          'action': {'type': 'url', 'url': 'https://shop.test/blog/$at'},
        },
    ],
  },
  'trending_searches': {
    'terms': [
      {'term': 'serum', 'searches': 41},
      {'term': 'عطر', 'searches': 30},
      {'term': 'sun cream', 'searches': 12},
    ],
  },
  'brand_showcase': {'brand': _brand},
  'category_showcase': {
    'showcase': {
      'banner': {
        'image': 'https://pictures.test/category.png',
        'title': 'Skin',
        'link': '/products',
      },
      'sub_categories': [
        {'id': 9, 'name': 'Serums', 'slug': 'serums'},
      ],
    },
  },
};

/// The things in a section, by their kind and their number: three of each, or two areas with one of
/// each kind in them.
Iterable<(String, int)> _standingIn(String type, List<String> kinds) =>
    type == 'container'
        ? [
            for (var at = 1; at <= 2; at++)
              for (final kind in kinds) (kind, at),
          ]
        : [
            for (final kind in kinds)
              for (var at = 1; at <= 3; at++) (kind, at),
          ];

/// One that is on, one that is over and one that is coming.
const List<Map<String, dynamic>> _datesOfAnOffer = [
  {
    'starts_at': '2020-01-01T00:00:00+03:00',
    'ends_at': '2090-03-04T00:00:00+03:00',
    'starts_said': '1 January 2020',
    'ends_said': '4 March 2090',
  },
  {
    'starts_at': '2020-01-01T00:00:00+03:00',
    'ends_at': '2020-02-02T00:00:00+03:00',
    'starts_said': '1 January 2020',
    'ends_said': '2 February 2020',
  },
  {
    'starts_at': '2089-05-06T00:00:00+03:00',
    'ends_at': null,
    'starts_said': '6 May 2089',
    'ends_said': null,
  },
];

Map<String, dynamic> _shaped(Map<String, dynamic> settings) => {
      ...settings,
      if (settings.containsKey('link'))
        'action': '${settings['link'] ?? ''}'.isEmpty ? null : _toAProduct,
      if (settings.containsKey('second_link'))
        'second_action':
            '${settings['second_link'] ?? ''}'.isEmpty ? null : _toAProduct,
    };

/// A section of [type] as a phone is sent it, with [settings] of its own, and with [ofBlock] on the
/// first of the things it holds, or of those of [ofKind] alone. [isBare] is a section its merchant
/// put on the page and left.
Map<String, dynamic> aSection(
  String type, {
  Map<String, dynamic> settings = const {},
  Map<String, dynamic> ofBlock = const {},
  String? ofKind,
  bool isBare = false,
}) {
  final own = <String, dynamic>{
    for (final MapEntry(:key, :value) in settingsOf(type).entries)
      key: isBare ? value['default'] : written(key, value),
    ...settings,
  };
  final kinds = isBare ? const <String>[] : blocksOf(type);
  final blocks = [
    for (final (kind, at) in _standingIn(type, kinds))
      {
        'id': at,
        'type': kind,
        'settings': _shaped({
          for (final MapEntry(:key, :value) in settingsOfBlock(kind).entries)
            key: written(key, value),
          if (settingsOfBlock(kind).containsKey('title'))
            'title': 'The title $at',
          if (settingsOfBlock(kind).containsKey('product_id')) 'product_id': at,
          if (type == 'faq') ...{
            'question': 'Question $at',
            'answer': 'Answer $at',
            'title': 'Question $at',
            'body': 'Answer $at',
          },
          // The first area is not as high as the one beside it.
          if (kind == 'text' && at == 2) 'content': 'One more line\n' * 6,
          if (kind == 'calendar_offer') ..._datesOfAnOffer[at - 1],
          if (at == 1 && (ofKind ?? kind) == kind) ...ofBlock,
        }),
      },
    if (type == 'testimonials' && !isBare)
      for (var at = 1; at <= 3; at++)
        {
          'id': at,
          'type': 'review',
          'settings': {
            'title': 'A customer',
            'body': 'It arrived in time.',
            'subtitle': 'Face serum',
            'rating': 5,
          },
        },
  ];

  return {
    'uuid': 'section-of-$type',
    'id': 1,
    'type': type,
    'variant': own['style'] ?? own['layout'],
    'component_version': 1,
    'settings': {..._shaped(own), if (!isBare) ...?_found[type]},
    'blocks': blocks,
    'cards': switch (type) {
      'banner_strip' when own['image'] != null => [_shaped(own)],
      'store_banner' when !isBare => [
          for (var at = 1; at <= 3; at++)
            _shaped({
              'image': 'https://pictures.test/banner$at.png',
              'title': 'Banner $at',
              'link': '/products',
            }),
        ],
      _ when kinds.any(_cards.contains) => [
          for (final block in blocks)
            {
              ...block['settings'] as Map<String, dynamic>,
              'subtitle': (block['settings'] as Map)['subtitle'] ??
                  (block['settings'] as Map)['body'],
              'images': [
                for (final key in const ['image', 'image_2', 'image_3'])
                  if ((block['settings'] as Map)[key] case final String image)
                    image,
              ],
            },
        ],
      _ => null,
    },
    'source':
        isBare ? {'kind': 'none'} : _sources[type] ?? const {'kind': 'inline'},
    'view_all': (_sources.containsKey(type) || type == 'blog_posts') &&
            own['view_all'] != false
        ? const {
            'type': 'collection',
            'collection': 'all',
            'url': 'https://shop.test/products'
          }
        : const {'type': 'none'},
  };
}
