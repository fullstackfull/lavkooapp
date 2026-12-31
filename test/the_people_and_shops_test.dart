import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/screens/identities_screen.dart';
import 'package:syriapharmacy/features/identities/screens/identity_screen.dart';
import 'package:syriapharmacy/features/identities/widgets/beside_a_product.dart';
import 'package:syriapharmacy/features/identities/widgets/chosen_by.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/features/identities/widgets/people_called.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_list_card.dart';

import 'a_shop_of_fakes.dart';
import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'theme_v2/what_is_drawn.dart';
import 'theme_v2/worn.dart';

/// The people and shops of a shop: they are where the shop says it shows them, and nothing is asked for where it says nothing.
void main() {
  late _Server server;

  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    server = _Server();
    sl.registerSingleton(IdentityShop(dioClient: server));
    IdentityShop.hear(_told);
  });
  tearDown(() async {
    IdentityShop.hear(null);
    await sl.reset();
  });

  Future<void> show(WidgetTester tester, Widget screen,
      {String language = 'en',
      double textScale = 1,
      bool isSignedIn = false}) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            prefs),
        if (isSignedIn)
          ChangeNotifierProvider(
              create: (_) => AuthController(authServiceInterface: _SignedIn())),
      ],
      child:
          wearing(lookOf(), screen, language: language, textScale: textScale),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 900));
  }

  group('a shop that says nothing of them', () {
    for (final said in <Object?>[null, false, '']) {
      testWidgets('($said) is asked for nothing', (tester) async {
        IdentityShop.hear(said);
        expect(IdentityShop.isOn, isFalse);
        await show(
            tester,
            const Column(
                children: [ChosenBy(product: 7), PeopleCalled('noura')]));
        await show(tester,
            const IdentitiesScreen(kind: 'influencers', title: 'People'));
        await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));

        expect(server.asked, isEmpty);
        expect(find.byType(IdentityCard), findsNothing);
      });
    }
  });

  group('a person', () {
    test('without a name or an address is not shown', () {
      expect(Identity.fromJson({'slug': 'noura'}), isNull);
      expect(Identity.fromJson({'name': 'Noura'}), isNull);
      expect(Identity.fromJson('noura'), isNull);
    });

    test('of a design this build does not know is drawn as a portrait', () {
      expect(
          IdentityDesign.of('of-next-year'), IdentityDesign.influencerPortrait);
      expect(
          IdentityDesign.values.map((one) => one.key).toSet(), hasLength(12));
    });

    test('leads to no address that is not of the web', () {
      final page = IdentityPage.fromJson({
        ..._noura,
        'share_url': 'app:somewhere',
        'video': 'file:///film',
      })!;
      expect(page.shareUrl, isNull);
      expect(page.identity.video, isNull);
    });
  });

  for (final design in IdentityDesign.values) {
    testWidgets('a ${design.key} card fits in both directions', (tester) async {
      for (final (language, scale) in const [('ar', 1.0), ('en', 1.6)]) {
        for (final type in const ['identity_rail', 'identity_feature']) {
          await draw(
              tester,
              _section(type, {
                'title': 'Known faces',
                'card': design.key,
                'people': [
                  {..._noura, 'card': design.key},
                  {'slug': 'x', 'name': 'X', 'card': design.key},
                ],
              }),
              language: language,
              textScale: scale);
          expect(tester.takeException(), isNull);
          expect(
              find.textContaining('Noura', findRichText: true), findsOneWidget);
        }
      }
    });
  }

  testWidgets('one person stands on the card their merchant asked for',
      (tester) async {
    Future<(IdentityDesign?, double)> shown(String? card, double page) async {
      await draw(
          tester,
          _section('identity_feature', {
            if (card != null) 'card': card,
            'people': [
              {..._noura, 'card': 'store_logo'},
            ],
          }));
      tester.view.physicalSize = Size(page, 2400);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final one = find.byType(IdentityCard);

      return (
        tester.widget<IdentityCard>(one).design,
        tester.getSize(one).width
      );
    }

    final (usual, _) = await shown(null, 360);
    expect(usual, isNot(IdentityDesign.storeLogo));
    expect((await shown('as_set', 360)).$1, usual);

    final (asked, onAPhone) = await shown('store_logo', 360);
    expect(asked, IdentityDesign.storeLogo);
    expect(onAPhone, greaterThan(300));
    expect((await shown('store_logo', 900)).$2, 420);
  });

  testWidgets(
      'a section leads to its list, and one without people is not there',
      (tester) async {
    Map<String, dynamic> rail(Object? people, [Object? kind]) =>
        _section('identity_rail', {
          'title': null,
          'view_all': true,
          'people': people,
          'people_kind': kind,
        });

    await draw(
        tester, rail([_noura], const {'kind': 'k', 'title': 'Creators'}));
    expect(find.text('Creators'), findsOneWidget);
    expect(find.text(words('en', 'all')), findsOneWidget);

    await draw(tester, rail([_noura]));
    expect(find.text(words('en', 'all')), findsNothing);

    await draw(tester, rail(null, const {'kind': 'k', 'title': 'Creators'}));
    expect(find.text('Creators'), findsNothing);
    expect(server.asked, isEmpty, reason: 'the section brought its people');
  });

  testWidgets('a mosaic shows the first person large, the others around',
      (tester) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await draw(
        tester,
        _section('identity_rail', {
          'style': 'mosaic',
          'people': [
            for (final name in const ['Noura', 'Hind', 'Sara'])
              {..._noura, 'slug': name.toLowerCase(), 'name': name},
          ],
        }));
    expect(tester.takeException(), isNull);
    final widths = [
      for (final card in find.byType(IdentityCard).evaluate()) card.size!.width
    ];
    expect(widths, hasLength(3));
    expect(widths.first, greaterThan(widths[1] * 1.9));
    expect(widths[1], widths[2]);
  });

  for (final (type, style) in const [
    ('identity_feature', null),
    ('identity_rail', 'grid'),
    ('identity_rail', 'mosaic'),
  ]) {
    testWidgets('$type ${style ?? ''} of the whole width reaches both edges',
        (tester) async {
      tester.view.physicalSize = const Size(360, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<(double, double)> edges(String? width) async {
        await draw(
            tester,
            _section(type, {
              if (style != null) 'style': style,
              if (width != null) 'width': width,
              'people': [
                for (final name in const ['Noura', 'Hind'])
                  {..._noura, 'slug': name.toLowerCase(), 'name': name},
              ],
            }));
        expect(tester.takeException(), isNull);
        final cards = [
          for (var at = 0;
              at < find.byType(IdentityCard).evaluate().length;
              at++)
            tester.getRect(find.byType(IdentityCard).at(at)),
        ];
        return (
          cards.map((card) => card.left).reduce((a, b) => a < b ? a : b),
          cards.map((card) => card.right).reduce((a, b) => a > b ? a : b),
        );
      }

      final (left, right) = await edges(null);
      expect(left, greaterThan(0));
      expect(right, lessThan(360));
      expect(await edges('full'), (0, 360));
    });
  }

  testWidgets('a list goes on to its next page and is asked by name',
      (tester) async {
    await show(
        tester, const IdentitiesScreen(kind: 'influencers', title: 'People'));
    await tester.pump(const Duration(milliseconds: 900));

    expect(server.asked, [
      '/api/v1/profiles {kind: influencers, page: 1}',
      '/api/v1/profiles {kind: influencers, page: 2}',
    ]);
    expect(find.byType(IdentityCard), findsNWidgets(3));
    expect(find.text('Known faces'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nou');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(milliseconds: 900));
    expect(server.asked.last,
        '/api/v1/profiles {kind: influencers, page: 1, q: nou}');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a page shows what they chose, and what they say of it',
      (tester) async {
    for (final language in const ['en', 'ar']) {
      await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'),
          language: language);
      expect(tester.takeException(), isNull);
      expect(find.text('My evening'), findsOneWidget);
      expect(find.byType(ProductWidget), findsNWidgets(2));
      expect(find.text('First step'), findsOneWidget);
      expect(find.text('I never travel without it'), findsOneWidget);
      expect(
          find.byTooltip(words(language, 'share')).evaluate().length +
              find.bySemanticsLabel(words(language, 'share')).evaluate().length,
          greaterThan(0));
      expect(find.text(words(language, 'visit_store')), findsOneWidget);
    }
  });

  testWidgets(
      'a page is sent with the link of its person, as the shop gives it',
      (tester) async {
    final sent = <Object?>[];
    const sheet = MethodChannel('dev.fluttercommunity.plus/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(sheet,
        (call) async {
      sent.add((call.arguments as Map)['text']);
      return '';
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(sheet, null));

    for (final address in const [
      'https://shop.test/go/jk7n2qa',
      'https://shop.test/influencers/noura',
    ]) {
      server.shares = address;
      await tester.pumpWidget(const SizedBox());
      await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
      await tester.tap(find.byIcon(Icons.ios_share_rounded));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(sent, [
      'https://shop.test/go/jk7n2qa',
      'https://shop.test/influencers/noura',
    ]);

    server.shares = null;
    await tester.pumpWidget(const SizedBox());
    await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
    expect(find.byIcon(Icons.ios_share_rounded), findsNothing);
  });

  testWidgets('the settings of a shop are what its own app draws',
      (tester) async {
    Future<void> home(Map<String, dynamic> look) => draw(
        tester,
        _section('identity_rail', {
          'title': 'Known faces',
          'people': [
            {..._noura, ...look}
          ],
        }));
    Identity shown() =>
        tester.widget<IdentityCard>(find.byType(IdentityCard)).identity;

    // One shop with its creators on a portrait, another with its sellers by their mark.
    await home(const {});
    expect((shown().design, shown().shape, shown().typeLabel),
        (IdentityDesign.influencerPortrait, 'arch', 'Creator'));
    await tester.pumpWidget(const SizedBox());
    await home(const {
      'card': 'store_logo',
      'shape': 'round',
      'type_label': 'Seller',
    });
    expect((shown().design, shown().shape, shown().typeLabel),
        (IdentityDesign.storeLogo, 'round', 'Seller'));

    // A shop that switched them off, after one that had them.
    IdentityShop.hear(null);
    await tester.pumpWidget(const SizedBox());
    await show(tester,
        const IdentitiesScreen(kind: 'influencers', title: 'Known faces'));
    expect(find.byType(IdentityCard), findsNothing);
    expect(server.asked, isEmpty);
  });

  group('what a shop turned on later', () {
    testWidgets('a section shows the lists of the people, each leading to them',
        (tester) async {
      await draw(
          tester,
          _section('identity_rail', {
            'title': 'Lists',
            'people': <Object>[],
            'lists': [
              {
                'title': 'My evening',
                'products': 4,
                'pictures': ['https://x.test/1.webp', 'https://x.test/2.webp'],
                'by': _noura
              },
              {'title': 'Of nobody', 'products': 2},
            ],
          }));

      expect(find.byType(IdentityListCard), findsOneWidget);
      expect(find.text('My evening'), findsOneWidget);
      expect(find.text('${_noura['name']}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('an address that is none, or of a kind nobody knows, is left out', () {
      final page = IdentityPage.fromJson({
        ..._noura,
        'networks': [
          {'network': 'instagram', 'address': 'javascript:alert(1)'},
          {'network': 'of-next-year', 'address': 'https://next.test/noura'},
        ],
        'lists': [
          {
            'products': [
              {
                'product': _Server._product(1),
                'beside': {'kind': 'hologram', 'address': 'https://x.test/1'}
              },
              {
                'product': _Server._product(2),
                'beside': {
                  'kind': 'link',
                  'address':
                      'https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ'
                }
              },
            ]
          }
        ],
      })!;
      expect(page.identity.networks.single.network, 'of-next-year');
      expect(page.isFollowed, isNull);
      expect(page.lists.single.products.first.beside, isNull);
      expect('${page.lists.single.products.last.beside!.watchedAt}',
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
    });

    testWidgets('is not on the page of a shop that says nothing of it',
        (tester) async {
      await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
      expect(find.text(words('en', 'follow_them')), findsNothing);
      expect(find.byType(BesideTheProduct), findsNothing);
      expect(find.byTooltip('Instagram'), findsNothing);
    });

    testWidgets('others like them stand at the end of the page',
        (tester) async {
      for (final language in const ['en', 'ar']) {
        server.more = {
          'alike': [
            {..._noura, 'slug': 'hind', 'name': 'Hind'},
            {'name': 'Without an address'},
          ]
        };
        await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'),
            language: language);
        final other = find.textContaining('Hind', findRichText: true);
        await tester.scrollUntilVisible(other.first, 300,
            scrollable: find.byType(Scrollable).first);
        expect(tester.takeException(), isNull);
        expect(find.text(words(language, 'others_like_them')), findsOneWidget);
        expect(find.textContaining('Without an address', findRichText: true),
            findsNothing);
      }
    });

    testWidgets('stands on the page, and a visitor is asked to sign in first',
        (tester) async {
      server.more = {
        'followers': 13,
        'follows': false,
        'networks': _networks,
      };
      server.beside = {'kind': 'picture', 'address': 'https://p.test/1.png'};
      await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
      expect(find.text('${words('en', 'followers')}: 13'), findsOneWidget);
      expect(find.byTooltip('Instagram'), findsOneWidget);
      expect(find.byType(BesideTheProduct), findsOneWidget);

      await tester.tap(find.text(words('en', 'follow_them')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(words('en', 'please_login')), findsOneWidget);
      expect(server.asked, hasLength(1), reason: 'nothing was sent');
    });

    testWidgets('a customer follows and stops, by what the shop answers',
        (tester) async {
      server.more = {'follows': false, 'followers': 13};
      await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'),
          isSignedIn: true);
      await tester.tap(find.text(words('en', 'follow_them')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(server.asked.last, '/api/v1/profiles/noura/follow {follow: 1}');
      expect(find.text(words('en', 'you_follow_them')), findsOneWidget);
      expect(find.text('${words('en', 'followers')}: 14'), findsOneWidget);

      await tester.tap(find.text(words('en', 'you_follow_them')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(server.asked.last, '/api/v1/profiles/noura/follow {follow: 0}');
      expect(find.text(words('en', 'follow_them')), findsOneWidget);
    });

    testWidgets('the list shows only those one follows where it may be asked',
        (tester) async {
      await show(tester,
          const IdentitiesScreen(kind: 'influencers', title: 'Known faces'));
      expect(find.text(words('en', 'whom_i_follow')), findsNothing);

      server.mayAskForFollowed = true;
      await tester.pumpWidget(const SizedBox());
      await show(tester,
          const IdentitiesScreen(kind: 'influencers', title: 'Known faces'));
      await tester.tap(find.text(words('en', 'whom_i_follow')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(server.asked.last, contains('followed: 1'));
      expect(
          find.text(words('en', 'you_follow_nobody_here_yet')), findsOneWidget);
    });

    testWidgets('three networks at most stand on a card, in both directions',
        (tester) async {
      for (final design in IdentityDesign.values) {
        for (final (language, scale) in const [('ar', 1.0), ('en', 1.6)]) {
          await draw(
              tester,
              _section('identity_rail', {
                'title': 'Known faces',
                'people': [
                  {
                    ..._noura,
                    'card': design.key,
                    'networks': _networks,
                    'networks_on_card': true,
                  },
                ],
              }),
              language: language,
              textScale: scale);
          expect(tester.takeException(), isNull, reason: design.key);
          expect(find.byTooltip('LinkedIn'), findsNothing);
        }
      }
    });
  });

  testWidgets(
      'a page that is gone says so, and one that did not come asks again',
      (tester) async {
    server.fails = 404;
    await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
    expect(find.text(words('en', 'page_no_longer_here')), findsOneWidget);
    expect(find.byType(LavkooAskAgain), findsNothing);

    server.fails = 500;
    await tester.pumpWidget(const SizedBox());
    await show(tester, const IdentityScreen(slug: 'noura', name: 'Noura'));
    expect(find.byType(LavkooAskAgain), findsOneWidget);
  });

  testWidgets(
      'a product says who chose it, and a search finds who is called so',
      (tester) async {
    await show(
        tester,
        const SingleChildScrollView(
            child: Column(
                children: [PeopleCalled('noura'), ChosenBy(product: 7)])));
    expect(find.text(words('en', 'chosen_by')), findsOneWidget);
    expect(find.text('Light and quiet'), findsOneWidget);
    expect(find.text(words('en', 'people_and_shops')), findsOneWidget);
    expect(server.asked, [
      '/api/v1/profiles {q: noura}',
      '/api/v1/profiles/who-chose/7 null',
    ]);

    await show(tester, const PeopleCalled('n'));
    expect(server.asked, hasLength(2), reason: 'one letter calls nobody');
  });
}

const _told = {
  'kinds': [
    {'kind': 'influencers', 'title': 'Known faces'}
  ]
};

Map<String, dynamic> _section(String type, Map<String, dynamic> settings) => {
      'id': 1,
      'type': type,
      'settings': settings,
    };

const Map<String, dynamic> _noura = {
  'slug': 'noura',
  'name': 'Noura Al Salem with a rather long name',
  'initial': 'N',
  'type_label': 'Creator',
  'headline': 'The little that stays beautiful until the end of the evening',
  'about': 'Every product is tried for a whole month before it is here.',
  'is_verified': true,
  'is_person': true,
  'products': 3,
  'faces': ['https://pictures.test/1.png', 'https://pictures.test/2.png'],
  'video': 'https://films.test/1',
  'shape': 'arch',
  'ground': 'surface',
  'align': 'centre',
  'card': 'influencer_portrait',
};

const _networks = [
  {
    'network': 'instagram',
    'name': 'Instagram',
    'address': 'https://www.instagram.com/noura'
  },
  {'network': 'x', 'name': 'X', 'address': 'https://x.com/noura'},
  {
    'network': 'tiktok',
    'name': 'TikTok',
    'address': 'https://www.tiktok.com/@noura'
  },
  {
    'network': 'linkedin',
    'name': 'LinkedIn',
    'address': 'https://www.linkedin.com/in/noura'
  },
];

class _SignedIn extends LooseAuthService {
  @override
  bool isLoggedIn() => true;
}

/// The shop, which writes down what it was asked for.
class _Server implements DioClient {
  final asked = <String>[];
  int? fails;
  String? shares = 'https://shop.test/influencers/noura';

  /// What the page says beside the rest.
  Map<String, dynamic> more = const {};
  Map<String, dynamic>? beside;
  bool mayAskForFollowed = false;

  Object? _answer(String uri, Map<String, dynamic>? query) {
    if (uri.contains('/who-chose/')) {
      return {
        'profiles': [
          {..._noura, 'says': 'Light and quiet'}
        ]
      };
    }
    if (uri.endsWith('/noura')) {
      return {
        ..._noura,
        ...more,
        'share_url': shares,
        'shop_slug': 'house',
        'lists': [
          {
            'title': 'My evening',
            'intro': 'In this order',
            'products': [
              {'step': 'First step', 'product': _product(1), 'beside': beside},
              {'says': 'I never travel without it', 'product': _product(2)},
            ],
          },
          {'title': 'Nothing in it', 'products': <dynamic>[]},
        ],
      };
    }
    final page = query?['page'] as int? ?? 1;
    if (query?['followed'] == 1) {
      return {
        'title': 'Known faces',
        'followed': true,
        'profiles': <dynamic>[]
      };
    }
    return {
      if (mayAskForFollowed) 'followed': false,
      'kind': 'influencers',
      'title': 'Known faces',
      'text': 'Who we listen to',
      'total': 3,
      'page': page,
      'last_page': query?['q'] == null ? 2 : 1,
      'profiles': [
        for (var at = page; at < 3; at++) {..._noura, 'slug': 'noura-$page$at'}
      ],
    };
  }

  static Map<String, dynamic> _product(int id) => {
        'id': id,
        'name': 'Product $id',
        'slug': 'product-$id',
        'unit_price': 1500,
        'discount': 0,
        'discount_type': 'flat',
        'current_stock': 10,
        'min_qty': 1,
        'reviews_count': 0,
        'rating': <dynamic>[],
      };

  @override
  Future<Response<dynamic>> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    asked.add('$uri $queryParameters');
    final request = RequestOptions(path: uri);
    if (fails case final status?) {
      throw DioException(
          requestOptions: request,
          response: Response(requestOptions: request, statusCode: status));
    }
    return Response(
        requestOptions: request,
        statusCode: 200,
        data: _answer(uri, queryParameters));
  }

  @override
  Future<Response<dynamic>> post(String uri,
      {data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    asked.add('$uri $data');
    final follows = (data as Map)['follow'] == 1;
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'follows': follows, 'followers': follows ? 14 : 13});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
