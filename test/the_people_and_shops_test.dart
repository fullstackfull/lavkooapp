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
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/screens/identities_screen.dart';
import 'package:syriapharmacy/features/identities/screens/identity_screen.dart';
import 'package:syriapharmacy/features/identities/widgets/chosen_by.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/features/identities/widgets/people_called.dart';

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
      {String language = 'en', double textScale = 1}) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MultiProvider(
      providers: aShopOfFakes(
          DynamicThemeController(
              dynamicThemeServiceInterface: FakeThemeService()),
          ThemeEngine.buildRegistry(),
          prefs),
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

/// The shop, which writes down what it was asked for.
class _Server implements DioClient {
  final asked = <String>[];
  int? fails;
  String? shares = 'https://shop.test/influencers/noura';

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
        'share_url': shares,
        'shop_slug': 'house',
        'lists': [
          {
            'title': 'My evening',
            'intro': 'In this order',
            'products': [
              {'step': 'First step', 'product': _product(1)},
              {'says': 'I never travel without it', 'product': _product(2)},
            ],
          },
          {'title': 'Nothing in it', 'products': <dynamic>[]},
        ],
      };
    }
    final page = query?['page'] as int? ?? 1;
    return {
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
  dynamic noSuchMethod(Invocation invocation) => null;
}
