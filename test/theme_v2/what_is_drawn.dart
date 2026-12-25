import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
// It comes with the pictures the app shows; only a test puts another in its place.
// ignore: depend_on_referenced_packages
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

import '../a_shop_of_fakes.dart';
import 'a_film_that_plays.dart';
import 'worn.dart';

/// How a shop fails a section: it has none of what is asked for, or cannot be reached.
enum WhatIsWrong { nothing, broken }

/// The shop of the tests, which remembers what it was asked for.
class _AskedShop extends FakeThemeService {
  _AskedShop(
      {this.goesWrong, this.knowsLittle = false, this.brandsHaveLogos = false});

  final WhatIsWrong? goesWrong;

  /// Whether its products are sent with their names and prices and nothing else.
  final bool knowsLittle;
  final bool brandsHaveLogos;
  final Set<String> asked = {};

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) async {
    asked.add('${source.requestPath}');
    if (goesWrong == WhatIsWrong.broken) {
      return ApiResponseModel.withError('nobody answers');
    }
    if (goesWrong == WhatIsWrong.nothing) {
      return ApiResponseModel.withSuccess(
          FakeResponse(<String, dynamic>{'products': [], 'brands': []}));
    }
    final answer = await super.getSectionData(source);
    if (knowsLittle) return answer;
    // Its brands do not all begin with one letter.
    if (answer.response?.data case final List brands
        when '${source.requestPath}'.contains('brands')) {
      brands.add({
        'id': 9,
        'name': 'Aesop',
        'slug': 'aesop',
        if (brandsHaveLogos)
          'image_full_url': {'path': 'https://pictures.test/aesop.png'},
      });
    }
    // Its products are of a brand and of a category, and customers rated them.
    if (answer.response?.data case {'products': final List products}) {
      for (final product in products.cast<Map<String, dynamic>>()) {
        product['brand'] = {'id': 5, 'name': 'Lavkoo Care'};
        product['category'] = {'id': 9, 'name': 'Serums'};
        product['product_type'] = 'physical';
        product['reviews'] = [
          for (final rating in const [4, 5])
            {
              'id': rating,
              'product_id': product['id'],
              'customer_id': rating,
              'rating': rating,
              'status': 1,
            },
        ];
      }
    }
    return answer;
  }
}

/// Pictures that are still on their way, so that no test waits for a phone's storage.
class PicturesOnTheirWay implements BaseCacheManager {
  static void install() =>
      CachedNetworkImageProvider.defaultCacheManager = PicturesOnTheirWay();

  @override
  Stream<FileResponse> getFileStream(String url,
          {String? key, Map<String, String>? headers, bool? withProgress}) =>
      StreamController<FileResponse>().stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// The section on the page of a test, which is another one each time a page is drawn.
GlobalKey theSection = GlobalKey();

/// A page with one section on it, drawn on a phone, and where [pressed] says so, after a press on
/// the words it names.
Future<List<String>> draw(
  WidgetTester tester,
  Map<String, dynamic> section, {
  LavkooLook? look,
  Size screen = const Size(360, 800),
  String language = 'en',
  double textScale = 1,
  bool isReduced = false,
  String? pressed,
  double above = 0,
  double below = 0,
  WhatIsWrong? goesWrong,
  bool knowsLittle = false,
  bool brandsHaveLogos = false,
  List<Duration> at = const [
    Duration.zero,
    Duration(milliseconds: 120),
    Duration(milliseconds: 900),
  ],
}) async {
  final shop = _AskedShop(
      goesWrong: goesWrong,
      knowsLittle: knowsLittle,
      brandsHaveLogos: brandsHaveLogos);
  final controller = DynamicThemeController(dynamicThemeServiceInterface: shop);
  final prefs = await SharedPreferences.getInstance();
  if (section['type'] == 'recently_viewed') {
    for (final id in const [4, 3, 2, 1]) {
      await RecentlyViewed.add(id);
    }
  }
  final registry = ThemeEngine.buildRegistry();
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  AFilmThatPlays.only.told.clear();
  theSection = GlobalKey();
  await tester.pumpWidget(MultiProvider(
    key: UniqueKey(),
    providers: aShopOfFakes(controller, registry, prefs),
    child: wearing(
      look ?? lookOf(),
      SingleChildScrollView(
        child: Column(children: [
          SizedBox(height: above),
          SectionBoundary(
            anchor: theSection,
            section: ThemeSectionSchema.fromJson(section),
            registry: registry,
          ),
          SizedBox(height: below),
        ]),
      ),
      language: language,
      textScale: textScale,
      isReduced: isReduced,
    ),
  ));

  final seen = <String>[];
  var now = Duration.zero;
  for (final moment in at) {
    await tester.pump(moment - now);
    now = moment;
    if (pressed != null && find.text(pressed).evaluate().isNotEmpty) {
      await tester.tap(find.text(pressed).first, warnIfMissed: false);
      pressed = null;
      await tester.pump();
    }
    seen.add(_seen(tester));
  }

  final films = AFilmThatPlays.only.told.toList();
  AFilmThatPlays.only.told.clear();
  return [
    ...seen,
    'asked: ${shop.asked.join(', ')}',
    'films: ${films.where((said) => said != 'close').join(', ')}',
  ];
}

/// Takes the page away and lets everything that was waiting on it end.
Future<void> leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 12));
}

final RegExp _identity = RegExp(r'#[0-9a-f]{5}\b');
final RegExp _clock = RegExp(r'\d\d:\d\d:\d\d|"\d\d"');

/// What is told of a drawing that has nothing to do with how it looks.
const Set<String> _unseen = {
  'creator', 'semantics node', 'layer', 'needsCompositing', 'metrics', //
  'diagnosis',
};

/// Everything a person can see, hear or tap of the section, written down.
String _seen(WidgetTester tester) {
  final root = find.byType(MaterialApp);
  final lines = <String>[];
  void drawn(RenderObject box) {
    lines.add(<Object?>[
      box.runtimeType,
      for (final property in box.toDiagnosticsNode().getProperties())
        if (!_unseen.contains(property.name)) property.toStringDeep(),
      if (box is RenderParagraph) box.text.toStringDeep(),
    ].join(' ').replaceAll(_identity, '').replaceAll(_clock, 'the time'));
    box.visitChildren(drawn);
  }

  drawn(tester.renderObject(root));
  void read(Element element) {
    final line = switch (element.widget) {
      CachedNetworkImage(:final imageUrl, :final fit, :final alignment) =>
        'picture $imageUrl $fit $alignment',
      Semantics(:final properties) =>
        'said ${properties.label} ${properties.onTap != null}',
      InkResponse(:final onTap) => 'tap ${onTap != null}',
      ButtonStyleButton(:final onPressed) => 'button ${onPressed != null}',
      ColoredBox(:final color) => 'colour $color',
      ClipRRect(:final borderRadius) => 'corners $borderRadius',
      HtmlWidget(:final html) => 'words $html',
      CustomPaint(:final painter?) => 'paint ${painter.runtimeType}',
      _ => null,
    };
    if (line != null) lines.add(line);
    element.visitChildren(read);
  }

  read(tester.element(root));
  return lines.join('\n');
}

/// The colours the page is painted in, for what is drawn without words or widgets.
Future<List<int>> pixelsOf(WidgetTester tester, Size screen) async =>
    (await tester.runAsync(() async {
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image = await layer.toImage(Offset.zero & screen);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes!.buffer.asUint8List();
    }))!;

/// The first thing that is not alike in two drawings, for whoever reads a failed test.
String unlike(List<String> one, List<String> other) {
  for (var at = 0; at < one.length; at++) {
    final before = one[at].split('\n');
    final after = other[at].split('\n');
    for (var line = 0; line < before.length || line < after.length; line++) {
      final was = before.elementAtOrNull(line);
      final now = after.elementAtOrNull(line);
      if (was != now) return 'moment $at: $was\nis now: $now';
    }
  }
  return 'nothing';
}
