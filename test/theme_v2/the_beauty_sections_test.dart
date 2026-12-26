import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/brand_directory.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/experience_page_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// What the sections of a beauty shop do beyond being drawn: `every_setting_is_drawn_test.dart` and
/// `the_newer_sections_test.dart` draw each of them in every arrangement.
void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  const past = '2020-01-01T00:00:00+03:00';

  group('cards of campaigns in a row', () {
    Map<String, dynamic> campaigns(String arrangement,
            [List<String?> colours = const [
              '#F3D9DC',
              '#053522',
              null,
              '#7A1F2B'
            ]]) =>
        {
          ...aSection('content_columns',
              settings: {'arrangement': arrangement}),
          'blocks': [
            for (final (index, colour) in colours.indexed)
              {
                'id': index,
                'type': 'column',
                'settings': {
                  'title': 'Campaign $index',
                  'body': 'Words ' * (index + 1) * 5,
                  'action': const {
                    'type': 'product',
                    'id': 3,
                    'slug': 'serum',
                    'url': 'https://shop.test/product/serum',
                  },
                  'button_text': 'See $index',
                  'background': colour,
                },
              },
          ],
        };

    testWidgets('are swiped, are level and show the edge of the next',
        (tester) async {
      for (final language in const ['en', 'ar']) {
        await draw(tester, campaigns('rail'),
            language: language, screen: const Size(390, 844));
        Rect card(int index) => tester.getRect(find
            .ancestor(
                of: find.text('Campaign $index'),
                matching: find.byType(Container))
            .first);

        expect(card(0).height, card(1).height);
        expect(card(1).height, card(3).height);
        final isMirrored = language == 'ar';
        expect(isMirrored ? card(1).right : card(1).left,
            inInclusiveRange(1, 389));
        expect(isMirrored ? card(1).left < 0 : card(1).right > 390, isTrue);

        final before = card(1).left;
        await tester.drag(
            find.text('Campaign 0'), Offset(isMirrored ? 200 : -200, 0));
        await tester.pump();
        expect((card(1).left - before).abs(), greaterThan(150));
        await leave(tester);
      }
    });

    testWidgets('have words that are read on the colour of each',
        (tester) async {
      for (final arrangement in const ['rail', 'grid']) {
        await draw(tester, campaigns(arrangement));
        for (final (index, ground) in const [
          (0, Color(0xFFF3D9DC)),
          (1, Color(0xFF053522)),
          (3, Color(0xFF7A1F2B)),
        ]) {
          for (final words in ['Campaign $index', 'See $index']) {
            final text = tester.widget<Text>(find.text(words));
            expect(contrastOf(text.style!.color!, ground),
                greaterThanOrEqualTo(4.5),
                reason: '$words in a $arrangement');
          }
        }
        await leave(tester);
      }
    });
  });

  group('round subjects', () {
    Map<String, dynamic> subjects(String? arrangement, int count) => {
          ...aSection('interest_tiles', settings: {
            'style': 'circles',
            if (arrangement != null) 'arrangement': arrangement,
          }),
          'blocks': [
            for (var index = 0; index < count; index++)
              {
                'id': index,
                'type': 'interest',
                'settings': {'title': 'Subject $index'},
              },
          ],
        };

    testWidgets('stand in two rows that are swiped as one', (tester) async {
      for (final letters in const [1.0, 2.0]) {
        await draw(tester, subjects('two_rows', 15),
            screen: const Size(390, 844), textScale: letters);
        Offset at(int index) => tester.getTopLeft(find
            .ancestor(
                of: find.text('Subject $index'), matching: find.byType(Column))
            .first);

        expect(at(1).dx, at(0).dx);
        expect(at(1).dy, greaterThan(at(0).dy));
        expect(at(2).dx, greaterThan(at(0).dx));
        expect(at(2).dy, at(0).dy);

        final before = (at(4), at(5));
        await tester.drag(find.text('Subject 2'), const Offset(-60, 0));
        await tester.pump();
        expect(before.$1.dx - at(4).dx, greaterThan(20));
        expect(before.$1.dx - at(4).dx, closeTo(before.$2.dx - at(5).dx, .01));

        await tester.drag(find.text('Subject 4'), const Offset(-900, 0));
        await tester.pumpAndSettle();
        expect(find.text('Subject 14'), findsOneWidget);
        await leave(tester);
      }
    });

    testWidgets('stay in one row until somebody asks for two', (tester) async {
      for (final arrangement in const [null, 'wrap', 'rail']) {
        await draw(tester, subjects(arrangement, 4),
            screen: const Size(390, 844));
        expect(tester.getTopLeft(find.text('Subject 1')).dy,
            tester.getTopLeft(find.text('Subject 0')).dy,
            reason: '$arrangement');
        await leave(tester);
      }
    });
  });

  group('the end of a campaign', () {
    test('is what the server worked out, or what the merchant wrote', () {
      ThemeSectionSchema read(Map<String, dynamic> source, String? written) =>
          ThemeSectionSchema.fromJson({
            ...aSection('campaign_takeover', settings: {'ends_on': written}),
            'source': source,
          });

      final told = read({
        'kind': 'none',
        'ends_at': '2030-05-01T21:00:00+03:00',
        'deal_ends_at': past,
      }, '2031-01-01T00:00');
      expect(told.endsAt!.toUtc(), DateTime.utc(2030, 5, 1, 18));
      expect(read({'kind': 'none'}, '2031-01-01T00:00').endsAt, DateTime(2031));
      expect(read({'kind': 'none', 'ends_at': 'soon'}, null).endsAt, isNull);
    });

    testWidgets('takes it away, or only its clock, while it is looked at',
        (tester) async {
      Map<String, dynamic> endingAt(DateTime end, String whenOver) => {
            ...aSection('campaign_takeover',
                settings: {'when_over': whenOver, 'ends_on': null}),
            'source': {'kind': 'none', 'ends_at': end.toIso8601String()},
          };
      // The first page of a test takes its time, and the clock on the wall does not wait for it.
      await draw(tester, aSection('campaign_takeover'));

      for (final (whenOver, isLeft) in const [
        ('hide', false),
        ('keep', true)
      ]) {
        final end = DateTime.now().add(const Duration(seconds: 5));
        await draw(tester, endingAt(end, whenOver), at: const [Duration.zero]);
        expect(find.byType(ThemeClock), findsOneWidget);
        await tester.runAsync(() => Future.delayed(
            end.difference(DateTime.now()) +
                const Duration(milliseconds: 100)));
        await tester.pump(const Duration(seconds: 6));

        expect(find.byType(ThemeClock), findsNothing, reason: whenOver);
        expect(find.text('The title'), isLeft ? findsOneWidget : findsNothing,
            reason: whenOver);
        await leave(tester);
      }
    });

    testWidgets('has a second way in only where that leads somewhere',
        (tester) async {
      await draw(tester, aSection('campaign_takeover'));
      expect(find.byType(ThemeButton), findsNWidgets(2));
      await draw(
          tester, aSection('campaign_takeover', settings: {'second_link': ''}));
      expect(find.byType(ThemeButton), findsOneWidget);
      await leave(tester);
    });
  });

  group('a strip over the page', () {
    const text = 'The text';
    Map<String, dynamic> strip([Map<String, dynamic> settings = const {}]) =>
        aSection('floating_strip', settings: settings);

    testWidgets('comes after the seconds its merchant gave it', (tester) async {
      await draw(tester, strip({'after_seconds': 5}),
          at: const [Duration.zero, Duration(seconds: 4)]);
      expect(find.text(text), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(text), findsOneWidget);
      await leave(tester);
    });

    testWidgets('stays closed for its days, and then comes again',
        (tester) async {
      const at = [
        Duration.zero,
        Duration(milliseconds: 50),
        Duration(seconds: 1)
      ];
      final now = {'after_seconds': 0, 'closed_for_days': 3};
      await draw(tester, strip(now), at: at);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      expect(find.text(text), findsNothing);
      await leave(tester);

      await draw(tester, strip(now), at: at);
      expect(find.text(text), findsNothing, reason: 'it was closed');

      // The day it may come again is written down, and it is three days from now.
      final kept = await SharedPreferences.getInstance();
      final key = kept.getKeys().singleWhere((key) => key.contains('strip'));
      final until = DateTime.fromMillisecondsSinceEpoch(kept.getInt(key)!);
      expect(
          until.difference(DateTime.now()).inHours, inInclusiveRange(71, 72));

      await kept.setInt(
          key,
          DateTime.now()
              .subtract(const Duration(minutes: 1))
              .millisecondsSinceEpoch);
      await draw(tester, strip(now), at: at);
      expect(find.text(text), findsOneWidget, reason: 'its days are over');
      await leave(tester);
    });

    testWidgets('is gone once its offer is over', (tester) async {
      await draw(tester, strip({'after_seconds': 0, 'ends_on': past}));
      expect(find.text(text), findsNothing);
      await leave(tester);
    });

    testWidgets('lies above the bar of the screen, and not in the page',
        (tester) async {
      final sections = [
        ThemeSectionSchema.fromJson(strip({'after_seconds': 0})),
        ThemeSectionSchema.fromJson(aSection('section_heading')),
      ];
      final height = ValueNotifier<double>(0);
      final bar = GlobalKey();
      for (final language in ['en', 'ar']) {
        await _page(
          tester,
          Scaffold(
            extendBody: true,
            bottomNavigationBar: SizedBox(key: bar, height: 80),
            body: Builder(
              builder: (context) => Stack(fit: StackFit.expand, children: [
                FloatingStrips(sections: sections, height: height),
              ]),
            ),
          ),
          language: language,
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(seconds: 1));

        final strip = tester.getRect(find.byType(SectionBoundary));
        expect(find.text(text), findsOneWidget);
        expect(find.text('The title'), findsNothing,
            reason: 'the rest is left to the page');
        expect(strip.bottom,
            lessThanOrEqualTo(tester.getRect(find.byKey(bar)).top));
        expect(strip.left, greaterThanOrEqualTo(12));
        expect(strip.right, lessThanOrEqualTo(320 - 12));
        expect(height.value, strip.height);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pump();
        await tester.pump();
        expect(height.value, 0, reason: 'its room is given back');
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await leave(tester);
      }
    });

    testWidgets('of a page of its own is drawn once, over it', (tester) async {
      final service = _APublishedPage([
        strip({'after_seconds': 0}),
        aSection('section_heading'),
      ]);
      await _page(tester, const ExperiencePageScreen(slug: 'offers'),
          service: service);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(text), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.text(text)),
          findsNothing);
      await leave(tester);
    });

    // `around_the_screens_test.dart` has the bar to buy from, which a strip stands above.
    test('is only ever over what scrolls on a screen', () {
      final hosts = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              file.readAsStringSync().contains('FloatingStrips('))
            file.path.split('/').last,
      ];
      expect(hosts.toSet()..remove('floating_strips.dart'), {
        'home_screens.dart',
        'experience_page_screen.dart',
        'around_the_screen.dart',
      });
    });
  });

  group('messages that run', () {
    const first = {'text': 'Good morning'};
    final message = find.text('Good morning');

    testWidgets('run one way, and the other where their merchant asked',
        (tester) async {
      Future<double> step(
          Map<String, dynamic> settings, String language) async {
        await draw(
            tester, aSection('ticker', settings: settings, ofBlock: first),
            language: language);
        final before = tester.getTopLeft(message.first).dx;
        await tester.pump(const Duration(milliseconds: 500));
        return tester.getTopLeft(message.first).dx - before;
      }

      expect(await step({}, 'en'), isNegative);
      expect(await step({'reverse': true}, 'en'), isPositive);
      expect(await step({}, 'ar'), isPositive);
      expect(await step({'reverse': true}, 'ar'), isNegative);
      await leave(tester);
    });

    testWidgets('stand still for whoever asked for less movement',
        (tester) async {
      await draw(tester, aSection('ticker', ofBlock: first));
      expect(message.evaluate().length, greaterThan(1));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      await draw(tester, aSection('ticker', ofBlock: first), isReduced: true);
      expect(message, findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      await leave(tester);
    });

    testWidgets('are read once', (tester) async {
      final hearing = tester.ensureSemantics();
      await draw(tester, aSection('ticker', ofBlock: first));
      expect(find.bySemanticsLabel(RegExp('Good morning')), findsOneWidget);
      hearing.dispose();
      await leave(tester);
    });

    testWidgets('wait under a finger, and stop out of sight', (tester) async {
      await draw(tester, aSection('ticker', ofBlock: first), below: 3000);
      final finger =
          await tester.startGesture(tester.getCenter(find.byKey(theSection)));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await finger.up();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      final page = tester.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(3000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      await leave(tester);
    });
  });

  group('a story with its products', () {
    testWidgets('leads where its merchant said, or to all of them',
        (tester) async {
      ThemeAction leads() =>
          tester.widget<ThemeButton>(find.byType(ThemeButton)).action;

      await draw(tester, aSection('editorial_collection'));
      expect(leads().type, 'product');
      await draw(
          tester, aSection('editorial_collection', settings: {'link': ''}));
      expect(leads().type, isNot('product'));
      await leave(tester);
    });

    testWidgets('leaves no product alone in a row of two', (tester) async {
      final beside = aSection('editorial_collection', settings: {'limit': 3});
      final under = aSection('editorial_collection',
          settings: {'limit': 3, 'layout': 'wide'});
      for (final (section, screen, shown) in [
        (beside, const Size(360, 1600), 2),
        (beside, const Size(900, 1600), 2),
        (under, const Size(360, 1600), 2),
        // Four stand in a row here, and three of them leave no hole.
        (under, const Size(900, 1600), 3),
      ]) {
        await draw(tester, section, screen: screen);
        expect(find.byType(ProductWidget), findsNWidgets(shown),
            reason: '${section['settings']['layout']} on ${screen.width}');
      }
      await leave(tester);
    });
  });

  group('brands by their letter', () {
    ListedBrand brand(String name) => ListedBrand(name: name);
    Map<String, List<String>> lettersOf(List<String> names) => {
          for (final MapEntry(:key, :value)
              in brandsByLetter(names.map(brand).toList()).entries)
            key: [for (final brand in value) brand.name],
        };

    test('stand where the server puts them', () {
      expect(
          lettersOf([
            'العربية', 'أنوار', 'ابن سينا', 'إيلاف', 'الف', 'آرام', 'بيت', //
            'zara', 'Avène', '3INA', 'Zeta', 'é', '',
          ]),
          {
            'A': ['Avène'],
            'Z': ['zara', 'Zeta'],
            'É': ['é'],
            // The article goes, the alefs are one, and the name of three letters keeps its own.
            'ا': ['ابن سينا', 'آرام', 'الف', 'أنوار', 'إيلاف'],
            'ب': ['بيت'],
            'ع': ['العربية'],
            '#': ['', '3INA'],
          });
      expect(lettersOf([]).keys, isEmpty);
      expect(lettersOf(['9', 'b']).keys, ['B', '#']);
    });

    test('are found however their alef is written', () {
      final brands = [brand('أنوار'), brand('La Mer'), brand('بيت')];
      List<String> found(String words) =>
          [for (final brand in brandsNamed(words, brands)) brand.name];

      expect(found('انو'), ['أنوار']);
      expect(found('إنو'), ['أنوار']);
      expect(found(' MER '), ['La Mer']);
      expect(found(''), hasLength(3));
      expect(found('x'), isEmpty);
    });

    test('are read out of whatever the shop answers', () {
      expect(ListedBrand.from(null), isEmpty);
      expect(ListedBrand.from('no'), isEmpty);
      expect(ListedBrand.from({'brands': 'no'}), isEmpty);
      final read = ListedBrand.from({
        'total_size': 3,
        'brands': [
          {
            'id': 4,
            'name': 'Avène',
            'slug': 'avene',
            'image_full_url': {'path': 'https://pictures.test/a.png'}
          },
          {'id': 5, 'name': ' '},
          7,
        ],
      });
      expect(read.single.id, 4);
      expect(read.single.image, 'https://pictures.test/a.png');
    });

    testWidgets('are searched as they are typed, and say so when none is found',
        (tester) async {
      await draw(tester, aSection('brand_directory'));
      expect(find.text('Aesop'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'brand 3');
      await tester.pump();
      expect(find.text('Brand 3'), findsOneWidget);
      expect(find.text('Aesop'), findsNothing);
      await tester.enterText(find.byType(TextField), 'nobody');
      await tester.pump();
      expect(find.text('No brand has this name'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('are asked for as many as the directory shows', (tester) async {
      final seen = await draw(
          tester, aSection('brand_directory', settings: {'limit': 60}));
      expect(seen.join(), contains('/api/v1/brands?limit=60'));
      await leave(tester);
    });

    testWidgets('are jumped to by their letter', (tester) async {
      await draw(tester, aSection('brand_directory'),
          screen: const Size(360, 300), below: 1000);
      final before = tester.getTopLeft(find.text('Brand 1')).dy;
      await tester.tap(
          find.descendant(of: find.byType(InkWell), matching: find.text('B')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getTopLeft(find.text('Brand 1')).dy, lessThan(before));
      await leave(tester);
    });

    testWidgets('are asked for their logos only once they come near',
        (tester) async {
      String shown(List<String> seen) =>
          seen.lastWhere((s) => s.contains('Aesop'));
      const logos = {'style': 'logos'};
      expect(
          shown(await draw(tester, aSection('brand_directory', settings: logos),
              brandsHaveLogos: true)),
          contains('aesop.png'));
      final far = await draw(
          tester, aSection('brand_directory', settings: logos),
          brandsHaveLogos: true, above: 4000);
      expect(shown(far), isNot(contains('aesop.png')));
      await leave(tester);
    });
  });

  group('products side by side', () {
    testWidgets('tell only what the shop knows of them', (tester) async {
      final section = aSection('compare_products');
      await draw(tester, section);
      for (final fact in ['Brand', 'Category', 'Rating', 'Availability']) {
        expect(find.text(fact), findsWidgets, reason: fact);
      }
      expect(find.text('Serums'), findsWidgets);
      expect(find.text('4.5 / 5 (2)'), findsWidgets);

      await draw(tester, section, knowsLittle: true);
      expect(find.byType(ProductWidget), findsWidgets);
      expect(find.text('Price'), findsWidgets);
      for (final fact in ['Brand', 'Category', 'Rating', 'Availability']) {
        expect(find.text(fact), findsNothing, reason: fact);
      }
      await leave(tester);
    });

    testWidgets('say in every cell whose fact it is', (tester) async {
      final hearing = tester.ensureSemantics();
      await draw(tester, aSection('compare_products'));
      expect(
          find.bySemanticsLabel('Product 1, Category: Serums'), findsOneWidget);
      hearing.dispose();
      await leave(tester);
    });
  });

  testWidgets('a picture is turned round for the direction it was asked for',
      (tester) async {
    for (final (type, settings) in const [
      ('campaign_takeover', <String, dynamic>{}),
      ('editorial_collection', <String, dynamic>{}),
      ('hero_banner', <String, dynamic>{}),
      ('banner_strip', <String, dynamic>{}),
      ('split_banner', <String, dynamic>{}),
      ('video_banner', <String, dynamic>{}),
      ('image_gallery', {'layout': 'masonry'}),
    ]) {
      for (final (mirror, language, isTurned) in const [
        ('none', 'en', false),
        ('in_left_to_right', 'en', true),
        ('in_left_to_right', 'ar', false),
        ('in_right_to_left', 'en', false),
        ('in_right_to_left', 'ar', true),
        ('upside_down', 'en', false),
      ]) {
        await draw(
            tester, aSection(type, settings: {...settings, 'mirror': mirror}),
            language: language);
        final turned = find.byWidgetPredicate((widget) =>
            widget is Transform && widget.transform.storage[0] == -1);
        expect(turned, isTurned ? findsWidgets : findsNothing,
            reason: '$type, $mirror in $language');
        // The picture and nothing that is read.
        expect(find.descendant(of: turned, matching: find.byType(Text)),
            findsNothing,
            reason: type);
      }
    }
    await leave(tester);
  });

  testWidgets('a point goes with the picture it is on', (tester) async {
    Future<double> pointIn(String mirror) async {
      await draw(
          tester,
          aSection('shop_the_look',
              settings: {'mirror': mirror}, ofBlock: {'product_id': 1}));
      final picture = tester.getRect(find.byType(ThemePicture).first);
      final point = find.byWidgetPredicate((widget) =>
          widget is Positioned &&
          widget.left != null &&
          widget.top != null &&
          widget.right == null);
      return (tester.getCenter(point.first).dx - picture.left) / picture.width;
    }

    final as = await pointIn('none');
    final turned = await pointIn('in_left_to_right');
    expect(as, closeTo(.3, .02));
    expect(turned, closeTo(.7, .02));
    await leave(tester);
  });

  testWidgets('the words of a strip go to the side they were moved to',
      (tester) async {
    const screen = Size(360, 700);
    Future<Rect> titleAt(String? place, String language,
        [Size screen = screen]) async {
      final section = aSection('banner_strip',
          settings: {'place': place, 'height_mobile': 480});
      await draw(tester, section, language: language, screen: screen);
      expect(tester.takeException(), isNull, reason: '$place');
      return tester.getRect(find.text('The title').last);
    }

    // A strip of before says nothing of it, and stays as it was.
    final before = await titleAt(null, 'en');
    expect(await titleAt('center', 'en'), before);
    expect(await titleAt('elsewhere', 'en'), before);

    for (final language in ['en', 'ar']) {
      for (final place in ['start', 'end']) {
        final moved = await titleAt(place, language);
        expect(moved.height, greaterThan(before.height * 1.3),
            reason: 'they are written large');
        expect(find.text('The title'), findsOneWidget);
        expect(moved.center.dy,
            greaterThan(tester.getRect(find.byKey(theSection)).center.dy),
            reason: 'at the foot');
      }
      final start = await titleAt('start', language, const Size(1000, 700));
      final end = await titleAt('end', language, const Size(1000, 700));
      expect(start.left < end.left, language == 'en');
    }
    await leave(tester);
  });

  testWidgets('every arrangement stands on a wide screen', (tester) async {
    for (final type in const [
      'campaign_takeover', 'floating_strip', 'ticker', //
      'editorial_collection', 'brand_directory', 'compare_products',
      'hero_banner', 'category_grid',
    ]) {
      final MapEntry(:key, value: field) = settingsOf(type).entries.firstWhere(
          (setting) =>
              const {'hero_style', 'style', 'layout'}.contains(setting.key),
          orElse: () => const MapEntry('none', {
                'options': ['']
              }));
      for (final arrangement in field['options'] as List) {
        for (final place in ['start', 'end']) {
          await draw(
              tester,
              aSection(type, settings: {
                key: arrangement,
                'place': place,
                'media_side': place,
                'after_seconds': 0,
              }),
              screen: const Size(900, 1200));
          expect(tester.takeException(), isNull, reason: '$type $arrangement');
        }
      }
    }
    await leave(tester);
  });

  testWidgets('what the shop cannot answer takes no room', (tester) async {
    for (final type in [
      'editorial_collection',
      'brand_directory',
      'compare_products',
    ]) {
      for (final shop in [WhatIsWrong.nothing, WhatIsWrong.broken]) {
        await draw(tester, aSection(type), goesWrong: shop);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull, reason: '$type $shop');
        expect(tester.getSize(find.byKey(theSection)).height, 0,
            reason: '$type $shop');
      }
    }
    await leave(tester);
  });
}

/// [screen] in an app with a shop behind it, on a phone 320 wide.
Future<void> _page(WidgetTester tester, Widget screen,
    {String language = 'en', FakeThemeService? service}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(MultiProvider(
    key: UniqueKey(),
    providers: aShopOfFakes(
        DynamicThemeController(
            dynamicThemeServiceInterface: service ?? FakeThemeService()),
        ThemeEngine.buildRegistry(),
        prefs),
    child: wearing(lookOf(), screen, language: language),
  ));
}

/// A shop whose merchant published one page.
class _APublishedPage extends FakeThemeService {
  _APublishedPage(this.sections);

  final List<Map<String, dynamic>> sections;

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload({
    String page = 'home',
    String? knownChecksum,
  }) async =>
      ApiResponseModel.withSuccess(ThemePayload.fromJson({
        'page': page,
        'checksum': 'one',
        'sections': sections,
      }));
}
