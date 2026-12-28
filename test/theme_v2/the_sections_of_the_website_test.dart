import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/section_forms.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shown_product.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// The shop's newsletter, as the network answers for it.
class _Newsletter implements HttpClientAdapter {
  _Newsletter(this.status, this.answer);

  final int? status;
  final Map<String, dynamic> answer;
  final List<RequestOptions> asked = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    final status = this.status;
    if (status == null) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'no network');
    }
    return ResponseBody.fromString(jsonEncode(answer), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// [section] on a page of an app, or on the page of the product [open].
Future<Widget> _standing(Map<String, dynamic> section,
    {String language = 'en',
    double textScale = 1,
    bool isReduced = false,
    int? open}) async {
  final registry = ThemeEngine.buildRegistry();
  return MultiProvider(
    key: UniqueKey(),
    providers: aShopOfFakes(
        DynamicThemeController(
            dynamicThemeServiceInterface: FakeThemeService()),
        registry,
        await SharedPreferences.getInstance()),
    child: wearing(
      lookOf(),
      OpenProduct(
        id: open,
        child: SingleChildScrollView(
          child: SectionBoundary(
              section: ThemeSectionSchema.fromJson(section),
              registry: registry),
        ),
      ),
      language: language,
      textScale: textScale,
      isReduced: isReduced,
    ),
  );
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<DioClient> clientOf(HttpClientAdapter network) async => DioClient(
        'https://shop.test',
        Dio()..httpClientAdapter = network,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance(),
      );

  group('the products a phone opened', () {
    test('are kept from the last to the first, each once, and not without end',
        () async {
      for (var id = 1; id <= 30; id++) {
        await RecentlyViewed.add(id);
      }
      await RecentlyViewed.add(20);

      final ids = await RecentlyViewed.ids();
      expect(ids.length, 24);
      expect(ids.take(4), [20, 30, 29, 28]);
      expect(ids.last, 7);
      expect(ids.where((id) => id == 20).length, 1);
    });

    test('are those of the storefront they were opened in', () async {
      addTearDown(() => StorefrontScope.publish(null));
      StorefrontScope.publish('AE');
      await RecentlyViewed.add(1);
      StorefrontScope.publish('KW');
      expect(await RecentlyViewed.ids(), isEmpty);
      await RecentlyViewed.add(2);
      StorefrontScope.publish('AE');
      expect(await RecentlyViewed.ids(), [1]);
    });

    test('are forgotten, of every storefront, when the customer signs out',
        () async {
      addTearDown(() => StorefrontScope.publish(null));
      StorefrontScope.publish('AE');
      await RecentlyViewed.add(1);
      StorefrontScope.publish('KW');
      await RecentlyViewed.add(2);
      final repository = AuthRepository(
          dioClient: await clientOf(_Newsletter(200, const {})),
          sharedPreferences: await SharedPreferences.getInstance());
      await repository.clearSharedData();

      expect(await RecentlyViewed.ids(), isEmpty);
      StorefrontScope.publish('AE');
      expect(await RecentlyViewed.ids(), isEmpty);
    });

    testWidgets('are asked for by their numbers, as many as its merchant set',
        (tester) async {
      final drawn = await draw(
          tester, aSection('recently_viewed', settings: {'limit': 3}),
          at: const [Duration.zero, Duration(seconds: 1)]);
      expect(drawn.firstWhere((line) => line.startsWith('asked')),
          endsWith('ids=1%2C2%2C3'));
      await leave(tester);
    });

    testWidgets('take no room where there are none', (tester) async {
      await tester.pumpWidget(await _standing(
          aSection('recently_viewed', settings: {'title': 'Seen before'})));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Seen before'), findsNothing);

      // And come as soon as there is one.
      await RecentlyViewed.add(5);
      for (var step = 0; step < 4; step++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Seen before'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('leave out the one being looked at', (tester) async {
      await RecentlyViewed.add(5);
      await tester.pumpWidget(await _standing(
          aSection('recently_viewed', settings: {'title': 'Seen before'}),
          open: 5));
      for (var step = 0; step < 4; step++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Seen before'), findsNothing);
      await leave(tester);
    });
  });

  group('the newsletter', () {
    Future<_Newsletter> write(WidgetTester tester, String address,
        {int? status = 200,
        Map<String, dynamic> answer = const {},
        String language = 'en',
        double textScale = 1}) async {
      final network = _Newsletter(status, answer);
      await GetIt.instance.reset();
      GetIt.instance
          .registerSingleton(SectionForms(dioClient: await clientOf(network)));
      addTearDown(GetIt.instance.reset);
      await tester.pumpWidget(await _standing(aSection('newsletter'),
          language: language, textScale: textScale));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byType(TextField), address);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return network;
    }

    final went = find.byIcon(Icons.check_circle_outline_rounded);
    final didNot = find.byIcon(Icons.error_outline_rounded);

    testWidgets('sends the address and tells what the shop said of it',
        (tester) async {
      final network = await write(tester, ' me@mail.test ',
          answer: {'subscribed': true, 'message': 'You are on the list'});

      expect(network.asked.single.method, 'POST');
      expect(network.asked.single.path, endsWith('/api/v1/newsletter'));
      expect(network.asked.single.data, {'email': 'me@mail.test'});
      expect(find.text('You are on the list'), findsOneWidget);
      expect(went, findsOneWidget);
      await leave(tester);
    });

    testWidgets('says why an address was not taken', (tester) async {
      await write(tester, 'me@mail.test', status: 422, answer: {
        'message': 'The given data was invalid.',
        'errors': {
          'email': ['This address cannot be written to'],
        },
      });
      expect(find.text('This address cannot be written to'), findsOneWidget);
      expect(went, findsNothing);
      expect(didNot, findsOneWidget);
      await leave(tester);
    });

    testWidgets('claims nothing where the shop broke or cannot be reached',
        (tester) async {
      for (final status in const [500, null]) {
        await write(tester, 'me@mail.test',
            status: status, answer: {'message': 'SQLSTATE of the shop'});
        expect(find.textContaining('SQLSTATE'), findsNothing);
        expect(
            find.text(words('en', 'the_address_was_not_sent')), findsOneWidget);
        expect(went, findsNothing);
      }
      await leave(tester);
    });

    testWidgets('does not trouble the shop with what is no address',
        (tester) async {
      final network = await write(tester, 'me at mail');
      expect(network.asked, isEmpty);
      expect(
          find.text(words('en', 'enter_valid_email_address')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('stands with large letters on a narrow phone', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await write(tester, 'me@mail.test',
          language: 'ar',
          textScale: 2,
          answer: {'subscribed': true, 'message': 'تم تسجيل بريدك'});
      expect(find.text('تم تسجيل بريدك'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  });

  testWidgets('a word others look for opens the search of the app on it',
      (tester) async {
    final registry = ThemeEngine.buildRegistry();
    final router = GoRouter(navigatorKey: navigatorKey, routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: SectionBoundary(
              section:
                  ThemeSectionSchema.fromJson(aSection('trending_searches')),
              registry: registry),
        ),
      ),
      GoRoute(
        path: RouterHelper.searchScreen,
        builder: (context, state) =>
            Text('looks for ${state.uri.queryParameters['words']}'),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: aShopOfFakes(
          DynamicThemeController(
              dynamicThemeServiceInterface: FakeThemeService()),
          registry,
          await SharedPreferences.getInstance()),
      child: MaterialApp.router(
          theme: signatureTheme(lookOf(), languageCode: 'en'),
          localizationsDelegates: appLocalizations,
          routerConfig: router),
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('عطر'));
    await tester.pumpAndSettle();

    expect(find.text('looks for عطر'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('the shop is shown with its pictures, and says when it is closed',
      (tester) async {
    Map<String, dynamic> showcase(Map<String, dynamic> shop) {
      final section = aSection('vendor_showcase', settings: {'title': null});
      final settings = section['settings'] as Map<String, dynamic>;
      settings['shop'] = {...settings['shop'] as Map<String, dynamic>, ...shop};
      return section;
    }

    Set<String> pictures() => {
          for (final picture in tester
              .widgetList<CustomImageWidget>(find.byType(CustomImageWidget)))
            picture.image,
        };

    await tester.pumpWidget(await _standing(showcase({})));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('House of Oud'), findsOneWidget);
    expect(find.text(words('en', 'closed_now')), findsNothing);
    expect(
        pictures(),
        containsAll([
          'https://pictures.test/shop.png',
          'https://pictures.test/cover.png'
        ]));

    // A picture the shop says is not there is not asked for.
    await tester.pumpWidget(await _standing(showcase({
      'temporary_close': 1,
      'banner_full_url': {'key': null, 'path': null, 'status': 404},
    })));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(words('en', 'closed_now')), findsOneWidget);
    expect(pictures(), isNot(contains('https://pictures.test/cover.png')));
    await leave(tester);
  });

  for (final (language, isReduced) in const [
    ('en', false),
    ('ar', false),
    ('en', true),
  ]) {
    testWidgets(
        'the tags of a clearance stay behind when the rail is pushed: $language, ${isReduced ? 'without' : 'with'} motion',
        (tester) async {
      final section = aSection('clearance_sale', settings: {'style': 'rail'});
      await tester.pumpWidget(
          await _standing(section, language: language, isReduced: isReduced));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      final tag = find.byType(ShownProduct).first;

      /// How far off the plumb line it hangs: above nothing while its foot is to the left.
      double angle() {
        final box = tester.renderObject<RenderBox>(tag);
        final along = box.localToGlobal(const Offset(100, 0)) -
            box.localToGlobal(Offset.zero);
        return along.dy;
      }

      expect(angle(), closeTo(0, .01));
      final rail = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .map((one) => one.position)
          .firstWhere((one) => one.axis == Axis.horizontal);
      rail.jumpTo(30);
      await tester.pump();
      expect(
          angle(),
          switch ((language, isReduced)) {
            (_, true) => closeTo(0, .01),
            ('ar', _) => greaterThan(1),
            _ => lessThan(-1),
          });
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(angle(), closeTo(0, .1));
      await leave(tester);
    });
  }

  for (final (language, brightness, textScale, width) in const [
    ('en', Brightness.light, 1.0, 390.0),
    ('ar', Brightness.dark, 1.0, 390.0),
    ('ar', Brightness.light, 2.0, 320.0),
    ('en', Brightness.dark, 2.0, 320.0),
    ('ar', Brightness.light, 1.0, 1000.0),
  ]) {
    testWidgets(
        'every arrangement stands in $language, ${brightness.name}, $textScale, $width',
        (tester) async {
      for (final (type, styles) in const [
        ('recently_viewed', ['rail', 'grid']),
        ('newsletter', ['panel', 'inline', 'split']),
        ('blog_posts', ['cards', 'list', 'featured']),
        ('trending_searches', ['chips', 'ranked']),
        ('vendor_showcase', ['rail', 'grid']),
      ]) {
        for (final style in styles) {
          final drawn = await draw(
              tester, aSection(type, settings: {'style': style}),
              look: lookOf(const {}, brightness),
              language: language,
              textScale: textScale,
              screen: Size(width, 1600),
              at: const [Duration.zero, Duration(seconds: 1)]);
          expect(tester.takeException(), isNull, reason: '$type, $style');
          expect(tester.getSize(find.byKey(theSection)).height, greaterThan(40),
              reason: '$type, $style');
          expect(drawn, isNotEmpty);
        }
      }
      await leave(tester);
    });
  }

  testWidgets('what the page brought nothing for takes no room',
      (tester) async {
    for (final (type, settings, source)
        in <(String, Map<String, dynamic>, Map<String, dynamic>?)>[
      ('blog_posts', {'posts': <dynamic>[]}, null),
      ('trending_searches', {'terms': <dynamic>[]}, null),
      (
        'newsletter',
        {},
        {'kind': 'form', 'endpoint': 'https://elsewhere.test'}
      ),
      (
        'recently_viewed',
        {},
        {'kind': 'device', 'endpoint': 'https://elsewhere.test'}
      ),
    ]) {
      final section = aSection(type);
      await draw(tester, {
        ...section,
        'settings': {...section['settings'] as Map, ...settings},
        if (source != null) 'source': source,
      });
      expect(tester.getSize(find.byKey(theSection)).height, 0, reason: type);
    }
    await leave(tester);
  });
}
