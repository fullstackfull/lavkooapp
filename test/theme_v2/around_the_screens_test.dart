import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/screen_head.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// The screens a merchant may arrange something around, as the shop names them.
const Set<String> _screens = {
  'shop-products', 'shop-category', 'shop-categories', 'shop-brands', //
  'shop-brand', 'shop-offers', 'shop-search', 'shop-product', 'shop-vendors',
  'shop-vendor', 'shop-cart', 'shop-checkout', 'shop-account', 'shop-wishlist',
  'shop-orders', 'shop-wallet', 'shop-loyalty', 'shop-contact', 'shop-content',
};

/// A shop whose merchant arranged [around] the screen [slug], and whose answer is held until
/// [answers] is let go.
class _Shop extends FakeThemeService {
  _Shop(this.slug, this.around, {this.bySubject = false});

  final String slug;

  /// Whether what stands there differs by what the screen shows.
  final bool bySubject;
  List<Map<String, dynamic>>? around;
  final Completer<void> answers = Completer();
  final List<String> asked = [];

  Map<String, dynamic> _page(
          String page, List<Map<String, dynamic>> sections) =>
      {
        'page': page,
        'revision': 3,
        'screens': [slug],
        if (bySubject) 'screens_by_subject': [slug],
        'sections': sections,
      };

  @override
  Future<ThemeRevision> getRevision() async => ThemeRevision.fromJson(
      {'revision': 3, 'content_stamp': 'three', 'schema_version': 1});

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload({
    String page = 'home',
    String? knownChecksum,
  }) async {
    if (page != 'header') asked.add(page);
    if (page == 'home') {
      return ApiResponseModel.withSuccess(
          ThemePayload.fromJson(_page(page, [_words('Of the home')])));
    }
    await answers.future;
    final sections = around;
    return sections == null
        ? ApiResponseModel.withError('the shop cannot be reached')
        : ApiResponseModel.withSuccess(
            ThemePayload.fromJson(_page(page, sections)));
  }
}

Map<String, dynamic> _words(String title) => {
      ...aSection('section_heading', settings: {'title': title}),
      'uuid': title,
    };

/// The one picture with a heading on it that the starter theme puts over most screens, as the shop sends it.
Map<String, dynamic> _aPicture(
        {Map<String, dynamic> settings = const {},
        Map<String, dynamic> card = const {}}) =>
    {
      'uuid': 'the-picture',
      'type': 'banner_strip',
      'settings': {
        'place': 'start',
        'height': 260,
        'height_mobile': 260,
        'overlay': 0,
        'mirror': 'in_left_to_right',
        'padding_top': 40,
        ...settings,
      },
      'cards': [
        {
          'type': 'banner',
          'image': 'https://shop.test/wide.webp',
          'image_mobile': 'https://shop.test/high.webp',
          'title': 'All that we have',
          'subtitle': 'A sentence under it.',
          'text_color': '#ffffff',
          ...card,
        },
      ],
    };

Map<String, dynamic> _itself([Map<String, dynamic> settings = const {}]) =>
    aSection('page_core', settings: settings);

/// A screen of the app: it has something typed into it, a list that goes on, and a bar below.
class _Screen extends StatefulWidget {
  const _Screen(
      {required this.slug,
      this.rows = 3,
      this.total,
      this.next,
      this.isEmpty,
      this.field,
      this.isNamedByItsHead = false});

  final Widget? field;
  final ValueNotifier<bool>? isEmpty;

  final String slug;
  final int rows;
  final int? total;
  final void Function()? next;
  final bool isNamedByItsHead;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  final ScrollController _scroll = ScrollController();
  late int _rows = widget.rows;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([widget.isEmpty]),
      builder: (context, _) => _page(context));

  Widget _page(BuildContext context) => LavkooPage(
        title: 'The screen',
        screen: widget.slug,
        isNamedByItsHead: widget.isNamedByItsHead,
        field: widget.field,
        isEmpty: widget.isEmpty?.value ?? false,
        controller: _scroll,
        bottom: const SizedBox(height: 70, child: Text('Buy')),
        slivers: [
          const SliverToBoxAdapter(child: TextField()),
          LavkooPager(
            controller: _scroll,
            totalSize: widget.total ?? _rows,
            offset: _rows ~/ widget.rows,
            limit: widget.rows,
            onPaginate: (offset) async {
              widget.next?.call();
              setState(() => _rows += widget.rows);
            },
            sliver: SliverList.builder(
              itemCount: _rows,
              itemBuilder: (context, at) => SizedBox(
                  height: 120,
                  child: Text('Row $at, ${LavkooProducts.columnsOf(context)}')),
            ),
          ),
        ],
      );
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> open(WidgetTester tester, _Shop shop, Widget screen,
      {String language = 'en',
      double textScale = 1,
      Size size = const Size(390, 844),
      Brightness brightness = Brightness.light}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    final controller =
        DynamicThemeController(dynamicThemeServiceInterface: shop);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: aShopOfFakes(controller, ThemeEngine.buildRegistry(), prefs),
      child: wearing(lookOf(const {}, brightness), screen,
          language: language, textScale: textScale),
    ));
    await tester.pump();
    await tester.pump();
  }

  Future<void> answer(WidgetTester tester, _Shop shop) async {
    shop.answers.complete();
    await tester.pump();
    await tester.pump();
    for (var step = 0; step < 4; step++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Finder text(String words) => find.text(words, skipOffstage: false);

  test('every screen the shop knows has something around it in the app', () {
    final named = <String>{};
    final slug = RegExp("'(shop-[a-z]+)'");
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File ||
          !file.path.endsWith('_screen.dart') &&
              !file.path.endsWith('_screen1.dart') &&
              !file.path.endsWith('_screen_view.dart')) {
        continue;
      }
      named.addAll(slug
          .allMatches(file.readAsStringSync())
          .map((found) => found.group(1)!));
    }
    expect(named, _screens);
  });

  for (final (language, brightness, textScale, width) in const [
    ('en', Brightness.light, 1.0, 390.0),
    ('ar', Brightness.dark, 1.0, 390.0),
    ('ar', Brightness.light, 2.0, 320.0),
  ]) {
    testWidgets(
        'a screen stands between its sections, in $language, ${brightness.name}, $textScale, $width',
        (tester) async {
      final shop = _Shop('shop-orders',
          [_words('Before'), _itself(), _words('After'), _words('Last')]);
      await open(tester, shop, const _Screen(slug: 'shop-orders'),
          language: language,
          textScale: textScale,
          brightness: brightness,
          size: Size(width, 1600));

      // It is there, and can be used, before the shop answered.
      await tester.enterText(find.byType(TextField), 'mine');
      expect(text('Before'), findsNothing);
      await answer(tester, shop);

      expect(find.text('mine'), findsOneWidget);
      double top(String words) => tester.getTopLeft(text(words)).dy;
      expect(top('Before'),
          lessThan(tester.getTopLeft(find.byType(TextField)).dy));
      expect(top('After'), greaterThan(top('Row 2, 2')));
      expect(top('Last'), greaterThan(top('After')));
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  testWidgets(
      'a screen is alone where the shop cannot be reached, and asks once',
      (tester) async {
    final shop = _Shop('shop-orders', null);
    await open(tester, shop, const _Screen(slug: 'shop-orders'));
    await answer(tester, shop);
    await tester.pump(const Duration(seconds: 5));

    expect(text('Row 0, 2'), findsOneWidget);
    expect(shop.asked, ['home', 'shop-orders']);
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('nothing is asked for a screen nobody arranged', (tester) async {
    final shop = _Shop('shop-orders', [_words('After')]);
    await open(tester, shop, const _Screen(slug: 'shop-wallet'));
    await answer(tester, shop);

    expect(shop.asked, ['home']);
    expect(text('After'), findsNothing);
    await leave(tester);
  });

  testWidgets(
      'the shop is told the brand of the screen only where that decides what stands there',
      (tester) async {
    const page = LavkooPage(
        title: 'A brand',
        screen: 'shop-brand',
        subject: {'brand_id': '5'},
        slivers: []);

    final same = _Shop('shop-brand', [_words('Of every brand')]);
    await open(tester, same, page);
    await answer(tester, same);
    expect(same.asked, ['home', 'shop-brand']);
    await leave(tester);

    final own = _Shop('shop-brand', [_words('Of this brand')], bySubject: true);
    await open(tester, own, page);
    await answer(tester, own);
    expect(own.asked, ['home', 'shop-brand&brand_id=5']);
    expect(text('Of this brand'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('another department on the same screen brings its own sections',
      (tester) async {
    final shop =
        _Shop('shop-category', [_words('Kept for some')], bySubject: true);
    final department = ValueNotifier('3');
    addTearDown(department.dispose);
    await open(
        tester,
        shop,
        ValueListenableBuilder<String>(
            valueListenable: department,
            builder: (context, id, _) => LavkooPage(
                title: 'A department',
                screen: 'shop-category',
                subject: {'category_id': id},
                slivers: const [])));
    await answer(tester, shop);
    expect(text('Kept for some'), findsOneWidget);

    shop.around = [_itself()];
    department.value = '4';
    for (var step = 0; step < 3; step++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(shop.asked, [
      'home',
      'shop-category&category_id=3',
      'shop-category&category_id=4',
    ]);
    expect(text('Kept for some'), findsNothing);
    await leave(tester);
  });

  testWidgets('without a row for the screen everything stands under it',
      (tester) async {
    final shop = _Shop('shop-orders', [_words('Some'), _words('More')]);
    await open(tester, shop, const _Screen(slug: 'shop-orders'));
    await answer(tester, shop);

    expect(tester.getTopLeft(text('Some')).dy,
        greaterThan(tester.getTopLeft(text('Row 2, 2')).dy));
    await leave(tester);
  });

  testWidgets('what is under a screen follows right after an empty list',
      (tester) async {
    const nothing = SliverFillRemaining(
        hasScrollBody: false,
        child: Center(key: Key('nothing'), child: Text('Nothing here')));
    const screen = LavkooPage(
        title: 'The screen', screen: 'shop-wishlist', slivers: [nothing]);
    const size = Size(390, 844);

    // Alone it has the whole screen to itself.
    final alone = _Shop('shop-wishlist', [_itself()]);
    await open(tester, alone, screen);
    await answer(tester, alone);
    expect(tester.getSize(find.byKey(const Key('nothing'))).height,
        greaterThan(size.height / 2));
    await leave(tester);

    final shop = _Shop('shop-wishlist', [_itself(), _words('After')]);
    await open(tester, shop, screen);
    await answer(tester, shop);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(tester.getTopLeft(text('After')).dy, lessThan(size.height * 2 / 3));
    await leave(tester);
  });

  testWidgets('whoever has read on stays where they are', (tester) async {
    final shop = _Shop('shop-orders', [_words('Before'), _itself()]);
    await open(tester, shop, const _Screen(slug: 'shop-orders', rows: 30));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pump();
    final before = tester.getTopLeft(find.text('Row 9, 2'));
    await answer(tester, shop);

    expect(text('Before'), findsNothing);
    expect(tester.getTopLeft(find.text('Row 9, 2')), before);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Before'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a list that goes on goes on, and what is under it comes last',
      (tester) async {
    var pages = 0;
    final shop = _Shop('shop-orders', [_itself(), _words('After')]);
    await open(tester, shop,
        _Screen(slug: 'shop-orders', rows: 10, total: 30, next: () => pages++));
    await answer(tester, shop);
    expect(text('After'), findsNothing);

    for (var step = 0; step < 8; step++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    expect(pages, 2);
    expect(find.text('Row 29, 2'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('nothing beside paying leads away from it', (tester) async {
    Map<String, dynamic> slider() => aSection('product_slider');
    for (final (slug, isThere) in const [
      ('shop-checkout', false),
      ('shop-cart', true),
      ('shop-orders', true),
    ]) {
      final shop = _Shop(slug, [_itself(), _words('After'), slider()]);
      await open(tester, shop, _Screen(slug: slug),
          size: const Size(390, 2400));
      await answer(tester, shop);
      expect(text('After'), findsOneWidget, reason: slug);
      expect(find.text('Product 1').evaluate().isNotEmpty, isThere,
          reason: slug);
      await leave(tester);
    }
  });

  testWidgets('what waits for an empty basket comes and goes with it',
      (tester) async {
    final shop = _Shop('shop-cart', [
      _itself(),
      _words('After'),
      {
        ..._words('Have a look at these'),
        'settings': {
          ..._words('Have a look at these')['settings'] as Map<String, dynamic>,
          'only_in_an_empty_basket': true,
        },
      },
    ]);
    final isEmpty = ValueNotifier(false);
    addTearDown(isEmpty.dispose);
    await open(tester, shop, _Screen(slug: 'shop-cart', isEmpty: isEmpty),
        size: const Size(390, 2400));
    await answer(tester, shop);
    for (final now in const [false, true, false]) {
      isEmpty.value = now;
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(text('After'), findsOneWidget);
      expect(text('Have a look at these'), now ? findsOneWidget : findsNothing);
    }
    await leave(tester);
  });

  testWidgets('nobody’s own markup stands beside what is a customer’s alone',
      (tester) async {
    for (final (slug, isThere) in const [
      ('shop-wallet', false),
      ('shop-contact', true),
    ]) {
      final shop = _Shop(slug, [
        _itself(),
        aSection('custom_html',
            settings: {'content': '<p>Written by hand</p>'}),
        _words('After'),
      ]);
      await open(tester, shop, _Screen(slug: slug),
          size: const Size(390, 2400));
      await answer(tester, shop);
      expect(text('After'), findsOneWidget);
      expect(
          find
              .textContaining('Written by hand', findRichText: true)
              .evaluate()
              .isNotEmpty,
          isThere,
          reason: slug);
      await leave(tester);
    }
  });

  testWidgets('its products stand as many in a row as fit of those asked for',
      (tester) async {
    for (final (asked, width, drawn) in const [
      (4, 390.0, 2),
      (4, 800.0, 4),
      (3, 800.0, 3),
      (5, 700.0, 4),
    ]) {
      final shop = _Shop('shop-products', [
        _itself({'columns': asked}),
      ]);
      await open(tester, shop, const _Screen(slug: 'shop-products'),
          size: Size(width, 1000));
      await answer(tester, shop);
      expect(find.text('Row 0, $drawn'), findsOneWidget,
          reason: '$asked of them on $width');
      await leave(tester);
    }
  });

  testWidgets('its name is written as its merchant chose', (tester) async {
    Future<double> middleOf(String heading) async {
      final shop = _Shop('shop-products', [
        _itself({'page_heading': heading}),
      ]);
      await open(tester, shop, const _Screen(slug: 'shop-products'));
      await answer(tester, shop);
      return tester.getCenter(find.text('The screen')).dx;
    }

    expect(await middleOf('center'), moreOrLessEquals(195, epsilon: 1));
    final usual = await middleOf('theme');
    expect(usual, lessThan(190));
    expect(await middleOf('plain'), usual);
    await leave(tester);
  });

  /// How strongly the header writes the name of the screen.
  double lightOfTheName(WidgetTester tester) => tester
      .widgetList<Opacity>(find.ancestor(
          of: find.text('The screen').first, matching: find.byType(Opacity)))
      .fold(1, (light, one) => light * one.opacity);

  testWidgets('its name is written once where its sections begin with it',
      (tester) async {
    final shop = _Shop('shop-products', [_words('The screen'), _itself()]);
    await open(tester, shop, const _Screen(slug: 'shop-products', rows: 12));
    expect(lightOfTheName(tester), 1);

    await answer(tester, shop);
    expect(find.text('The screen'), findsNWidgets(2));
    expect(lightOfTheName(tester), 0);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(lightOfTheName(tester), 1, reason: 'what it began with is gone');
    await leave(tester);
  });

  testWidgets(
      'a heading in other words names it only where no other page wears it',
      (tester) async {
    Future<double> under(Map<String, dynamic> first,
        {required bool isNamedByItsHead}) async {
      final shop = _Shop('shop-brands', [first, _itself()]);
      await open(tester, shop,
          _Screen(slug: 'shop-brands', isNamedByItsHead: isNamedByItsHead));
      await answer(tester, shop);
      final light = lightOfTheName(tester);
      await leave(tester);
      return light;
    }

    final heading = _words('In the words of its merchant');
    expect(await under(heading, isNamedByItsHead: true), 0);
    expect(await under(heading, isNamedByItsHead: false), 1);
    expect(
        await under(aSection('usp_strip', settings: {'title': 'A promise'}),
            isNamedByItsHead: true),
        1,
        reason: 'that is not a heading');
  });

  for (final (language, brightness, textScale, width) in const [
    ('en', Brightness.light, 1.0, 390.0),
    ('ar', Brightness.dark, 1.0, 390.0),
    ('en', Brightness.dark, 2.0, 320.0),
  ]) {
    testWidgets(
        'a page begins in the picture its merchant put over it, in $language, ${brightness.name}, $textScale, $width',
        (tester) async {
      final shop = _Shop('shop-products', [_aPicture(), _itself()]);
      await open(tester, shop, const _Screen(slug: 'shop-products', rows: 12),
          language: language,
          textScale: textScale,
          brightness: brightness,
          size: Size(width, 844));
      await answer(tester, shop);

      final head = find.byType(ScreenHead);
      expect(head, findsOneWidget);
      expect(
          tester
              .getRect(
                  find.descendant(of: head, matching: find.byType(PictureTile)))
              .topLeft,
          Offset.zero,
          reason: 'up to the edge of the glass');

      // The page keeps its own name, and what its merchant calls it stands small over that.
      final name = find.descendant(of: head, matching: find.text('The screen'));
      expect(tester.getBottomLeft(find.text('All that we have')).dy,
          lessThanOrEqualTo(tester.getTopLeft(name).dy));
      expect(tester.getBottomLeft(find.text('A sentence under it.')).dy,
          lessThan(tester.getTopLeft(find.byType(TextField)).dy));
      expect(tester.getTopLeft(find.text('All that we have')).dy,
          greaterThanOrEqualTo(60),
          reason: 'clear of the buttons over it');
      expect(lightOfTheName(tester), 0);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(lightOfTheName(tester), 1);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  testWidgets('after dark the field of the header has a ground over a picture',
      (tester) async {
    Color? groundOfTheField() => tester
        .widgetList<DecoratedBox>(find.ancestor(
            of: find.byKey(const Key('field')),
            matching: find.byType(DecoratedBox)))
        .map((box) => box.decoration)
        .whereType<ShapeDecoration>()
        .single
        .color;

    for (final (part, brightness, hasGround) in [
      (_aPicture(), Brightness.dark, true),
      (_aPicture(), Brightness.light, false),
      (_words('Some words'), Brightness.dark, false),
    ]) {
      final shop = _Shop('shop-products', [part, _itself()]);
      await open(
          tester,
          shop,
          const _Screen(
              slug: 'shop-products', field: SizedBox(key: Key('field'))),
          brightness: brightness);
      await answer(tester, shop);
      expect((groundOfTheField()?.a ?? 0) > .7, hasGround,
          reason: '$brightness');
      await leave(tester);
    }
  });

  testWidgets('a page named by its merchant is called what the picture says',
      (tester) async {
    final shop = _Shop('shop-brands', [_aPicture(), _itself()]);
    await open(tester, shop,
        const _Screen(slug: 'shop-brands', isNamedByItsHead: true));
    await answer(tester, shop);

    expect(find.text('All that we have'), findsOneWidget);
    expect(find.text('The screen'), findsOneWidget, reason: 'in the header');
    expect(lightOfTheName(tester), 0);
    await leave(tester);
  });

  testWidgets('a picture that does more than say what the page is stays in it',
      (tester) async {
    for (final (settings, card) in const [
      ({'section_scheme': 'dark'}, <String, dynamic>{}),
      ({'background': '#112233'}, <String, dynamic>{}),
      ({'padding_top': 0}, <String, dynamic>{}),
      ({'frame': 'box'}, <String, dynamic>{}),
      ({'place': 'center'}, <String, dynamic>{}),
      (<String, dynamic>{}, {'button_text': 'Have a look'}),
      (<String, dynamic>{}, {'badge': 'New'}),
      (<String, dynamic>{}, {'text_color': '#101010'}),
      (
        <String, dynamic>{},
        {
          'action': {'type': 'category', 'id': 5}
        }
      ),
    ]) {
      final shop = _Shop('shop-products',
          [_aPicture(settings: settings, card: card), _itself()]);
      await open(tester, shop, const _Screen(slug: 'shop-products'));
      await answer(tester, shop);

      final what = '$settings $card';
      expect(find.byType(ScreenHead), findsNothing, reason: what);
      expect(find.text('All that we have'), findsOneWidget, reason: what);
      expect(tester.getTopLeft(find.byType(CustomImageWidget).first).dy,
          greaterThan(60),
          reason: what);
      expect(lightOfTheName(tester), 1, reason: what);
      expect(tester.takeException(), isNull, reason: what);
      await leave(tester);
    }
  });

  testWidgets(
      'a strip stands above the bar of the screen, which it leaves free',
      (tester) async {
    final shop = _Shop('shop-orders', [
      _itself(),
      aSection('floating_strip',
          settings: {'text': 'On the way', 'after_seconds': 0}),
    ]);
    await open(tester, shop, const _Screen(slug: 'shop-orders', rows: 12));
    await answer(tester, shop);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.getBottomLeft(find.text('On the way')).dy,
        lessThan(tester.getTopLeft(find.text('Buy')).dy));
    // The end of the screen can be read above it.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Row 11, 2')).dy,
        lessThan(tester.getTopLeft(find.text('On the way')).dy));
    await leave(tester);
  });
}
