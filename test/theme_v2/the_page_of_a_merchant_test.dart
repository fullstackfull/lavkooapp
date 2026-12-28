import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/experience_page_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/page_cover.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// Answers with the page it is given at the time, or, held, once it is let go.
class _Shop extends FakeThemeService {
  _Shop(this.answer);

  ApiResponseModel<ThemePayload?> answer;
  Completer<void>? held;
  int timesAsked = 0;

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
      {String page = 'home', String? knownChecksum}) async {
    timesAsked++;
    await held?.future;
    return answer;
  }
}

ApiResponseModel<ThemePayload?> _pageOf(List<Map<String, dynamic>> sections,
        {String title = 'Skin care'}) =>
    ApiResponseModel.withSuccess(ThemePayload.fromJson({
      'page': 'skin-care',
      'title': title,
      'revision': 1,
      'sections': sections,
    }));

/// A part with a name above it and something as high as half a screen under it.
Map<String, dynamic> _part(String name) => {
      ...aSection('rich_text', settings: {
        'title': name,
        'content': '<p>${'One more line of it.<br>' * 14}</p>',
      }),
      'uuid': 'part-$name',
      'title': name,
    };

final Map<String, dynamic> _picture = aSection('banner_strip',
    isBare: true, settings: {'image': 'https://pictures.test/cover.png'});

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<_Shop> open(WidgetTester tester, _Shop shop,
      {String language = 'en', bool isReduced = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: aShopOfFakes(
          DynamicThemeController(dynamicThemeServiceInterface: shop),
          ThemeEngine.buildRegistry(),
          await SharedPreferences.getInstance()),
      child: wearing(lookOf(), const ExperiencePageScreen(slug: 'skin-care'),
          language: language, isReduced: isReduced),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return shop;
  }

  LavkooTabs chapters(WidgetTester tester) =>
      tester.widget<LavkooTabs>(find.byType(LavkooTabs));

  testWidgets('a page whose first part is one picture has it for a cover',
      (tester) async {
    await open(tester, _Shop(_pageOf([_picture, _part('Creams')])));

    expect(tester.takeException(), isNull);
    expect(find.byType(PageCover), findsOneWidget);
    expect(find.byType(NamedPlace), findsNothing);
    final cover = tester.element(find.byType(PageCover));
    expect(tester.getTopLeft(find.byType(PageCover)).dy,
        LavkooPage.headerOf(cover),
        reason: 'its words keep clear of the header, its picture goes under');
    await leave(tester);
  });

  for (final language in const ['ar', 'en']) {
    testWidgets('one without a picture opens with its name, in $language',
        (tester) async {
      await open(tester, _Shop(_pageOf([_part('Creams')])), language: language);

      expect(tester.takeException(), isNull);
      expect(
          find.descendant(
              of: find.byType(NamedPlace), matching: find.text('Skin care')),
          findsOneWidget);
      await leave(tester);
    });
  }

  testWidgets(
      'its name is not written twice where its first part begins with it',
      (tester) async {
    await open(tester, _Shop(_pageOf([_part('Skin care'), _part('Serums')])));

    expect(find.byType(NamedPlace), findsNothing);
    await leave(tester);
  });

  group('the names of its parts', () {
    final parts = [
      for (final name in const ['Creams', 'Serums', 'Masks', 'Oils'])
        _part(name)
    ];

    testWidgets('lead to them, and light up as they are read', (tester) async {
      await open(tester, _Shop(_pageOf([_picture, ...parts])));
      expect(chapters(tester).labels, ['Creams', 'Serums', 'Masks', 'Oils']);
      expect(chapters(tester).index, 0);

      await tester.tap(find.descendant(
          of: find.byType(LavkooTabs), matching: find.text('Masks')));
      await tester.pump();
      expect(chapters(tester).index, 2, reason: 'the light answers at once');
      await tester.pumpAndSettle();
      expect(chapters(tester).index, 2);
      final under = tester.getBottomLeft(find.byType(LavkooTabs)).dy;
      final masks = tester.getTopLeft(find.text('Masks').last).dy;
      expect(masks, inInclusiveRange(under - 1, under + 90));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 1600));
      await tester.pumpAndSettle();
      expect(chapters(tester).index, 0);
      await leave(tester);
    });

    testWidgets('lead there at once for whoever asked for less movement',
        (tester) async {
      await open(tester, _Shop(_pageOf([_picture, ...parts])), isReduced: true);
      final page =
          tester.widget<LavkooPage>(find.byType(LavkooPage)).controller!;
      await tester.tap(find.descendant(
          of: find.byType(LavkooTabs), matching: find.text('Serums')));
      await tester.pump();

      expect(page.offset, greaterThan(100));
      expect(page.position.isScrollingNotifier.value, isFalse);
      await leave(tester);
    });

    testWidgets('are not written for a page that is seen at a glance',
        (tester) async {
      await open(tester, _Shop(_pageOf([_picture, parts[0], parts[1]])));

      expect(find.byType(LavkooTabs), findsNothing);
      await leave(tester);
    });
  });

  group('asked for anew', () {
    Future<void> pull(WidgetTester tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('the page stays until the new one is there', (tester) async {
      final shop = await open(tester, _Shop(_pageOf([_part('Creams')])));
      shop
        ..held = Completer()
        ..answer = _pageOf([_part('Serums')]);
      await pull(tester);
      expect(shop.timesAsked, 2);
      expect(find.text('Creams'), findsOneWidget);

      shop.held!.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Creams'), findsNothing);
      expect(find.text('Serums'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('it stays as it is where no answer comes', (tester) async {
      final shop = await open(tester, _Shop(_pageOf([_part('Creams')])));
      shop.answer = ApiResponseModel.withError('nobody answers');
      await pull(tester);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Creams'), findsOneWidget);
      expect(find.byType(LavkooAskAgain), findsNothing);
      await leave(tester);
    });

    testWidgets('it is empty once its merchant took it away', (tester) async {
      final shop = await open(tester, _Shop(_pageOf([_part('Creams')])));
      shop.answer = ApiResponseModel.withError('page_gone');
      await pull(tester);
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(LavkooEmpty), findsOneWidget);
      await leave(tester);
    });
  });

  testWidgets('a page that did not come says so, and is asked for again',
      (tester) async {
    final shop =
        await open(tester, _Shop(ApiResponseModel.withError('nobody answers')));
    expect(find.byType(LavkooAskAgain), findsOneWidget);

    shop.answer = _pageOf([_part('Creams')]);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Creams'), findsOneWidget);
    await leave(tester);
  });
}
