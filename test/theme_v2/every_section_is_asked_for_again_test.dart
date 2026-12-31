import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_film_that_plays.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// Where what a section shows comes from.
enum _Comes {
  /// The section asks the shop for it, and has to ask again when it is older than a price may be.
  fromTheShop,

  /// It is written in the page itself, which the shop is asked about each time the app comes back.
  withThePage,
}

/// Every type of the theme builder. A new one belongs in here, and is drawn below as what it says it is.
const Map<String, _Comes> _sections = {
  'product_slider': _Comes.fromTheShop,
  'featured_deal': _Comes.fromTheShop,
  'clearance_sale': _Comes.fromTheShop,
  'deal_of_the_day': _Comes.fromTheShop,
  'flash_deal': _Comes.fromTheShop,
  'category_showcase': _Comes.fromTheShop,
  'brand_showcase': _Comes.fromTheShop,
  'vendor_showcase': _Comes.fromTheShop,
  'identity_feature': _Comes.fromTheShop,
  'bundle': _Comes.fromTheShop,
  'recently_viewed': _Comes.fromTheShop,
  'product_tabs': _Comes.fromTheShop,
  'category_grid': _Comes.fromTheShop,
  'brand_slider': _Comes.fromTheShop,
  'vendor_slider': _Comes.fromTheShop,
  'coupon_strip': _Comes.fromTheShop,
  'featured_product': _Comes.fromTheShop,
  'editorial_collection': _Comes.fromTheShop,
  'brand_directory': _Comes.fromTheShop,
  'compare_products': _Comes.fromTheShop,
  'shop_the_look': _Comes.fromTheShop,
  'routine': _Comes.fromTheShop,
  'hero_banner': _Comes.withThePage,
  'promotional_banner': _Comes.withThePage,
  'split_banner': _Comes.withThePage,
  'banner_mosaic': _Comes.withThePage,
  'banner_strip': _Comes.withThePage,
  'store_banner': _Comes.withThePage,
  'announcement_bar': _Comes.withThePage,
  'usp_strip': _Comes.withThePage,
  'stats_bar': _Comes.withThePage,
  'testimonials': _Comes.withThePage,
  'faq': _Comes.withThePage,
  'interest_tiles': _Comes.withThePage,
  'price_tiles': _Comes.withThePage,
  'app_download': _Comes.withThePage,
  'stories': _Comes.withThePage,
  'branches': _Comes.withThePage,
  'before_after': _Comes.withThePage,
  'identity_rail': _Comes.withThePage,
  'shipping_cutoff': _Comes.withThePage,
  'custom_html': _Comes.withThePage,
  'rich_text': _Comes.withThePage,
  'section_heading': _Comes.withThePage,
  'button_group': _Comes.withThePage,
  'content_columns': _Comes.withThePage,
  'container': _Comes.withThePage,
  'content_tabs': _Comes.withThePage,
  'countdown': _Comes.withThePage,
  'social_links': _Comes.withThePage,
  'quote': _Comes.withThePage,
  'offer_calendar': _Comes.withThePage,
  'video_banner': _Comes.withThePage,
  'brand_story': _Comes.withThePage,
  'image_gallery': _Comes.withThePage,
  'campaign_takeover': _Comes.withThePage,
  'floating_strip': _Comes.withThePage,
  'ticker': _Comes.withThePage,
  'product_signs': _Comes.withThePage,
  'trending_searches': _Comes.withThePage,
  'blog_posts': _Comes.withThePage,
  'newsletter': _Comes.withThePage,
  'spacer': _Comes.withThePage,
  'divider': _Comes.withThePage,
  'page_core': _Comes.withThePage,
};

class _Shop extends FakeThemeService {
  int asked = 0;
  int askedAboutThePage = 0;

  /// Holds the answers back until it is completed.
  Completer<void>? isSlow;
  bool isOutOfReach = false;

  @override
  Future<ThemeRevision> getRevision() {
    askedAboutThePage++;
    return super.getRevision();
  }

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) async {
    asked++;
    await isSlow?.future;
    return isOutOfReach
        ? ApiResponseModel.withError('nobody answers')
        : super.getSectionData(source);
  }
}

void main() {
  late DateTime clock;
  late _Shop shop;

  setUpAll(readTheAppsLetters);
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AFilmThatPlays.install();
    PicturesOnTheirWay.install();
    clock = DateTime.now();
    HowFresh.now = () => clock;
    HowFresh.keepsFor = const Duration(minutes: 5);
    shop = _Shop();
  });
  tearDown(() => HowFresh.now = DateTime.now);

  Future<void> show(WidgetTester tester, String type) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await SharedPreferences.getInstance();
    for (final id in const [2, 1]) {
      await RecentlyViewed.add(id);
    }
    final registry = ThemeEngine.buildRegistry();
    await tester.pumpWidget(MultiProvider(
      providers: aShopOfFakes(
          DynamicThemeController(dynamicThemeServiceInterface: shop),
          registry,
          prefs),
      child: wearing(
        lookOf(),
        SingleChildScrollView(
          child: SectionBoundary(
            section: ThemeSectionSchema.fromJson(aSection(type)),
            registry: registry,
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  }

  /// The app lies in the background for [time], and is opened again.
  Future<void> comesBackAfter(WidgetTester tester, Duration time) async {
    void isNow(AppLifecycleState state) {
      HowFresh.follow(state);
      tester.binding.handleAppLifecycleStateChanged(state);
    }

    isNow(AppLifecycleState.inactive);
    isNow(AppLifecycleState.hidden);
    isNow(AppLifecycleState.paused);
    clock = clock.add(time);
    isNow(AppLifecycleState.hidden);
    isNow(AppLifecycleState.inactive);
    isNow(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  List<String> words(WidgetTester tester) => [
        for (final text in tester.widgetList<RichText>(find.byType(RichText)))
          if (!RegExp(r'\d\d:\d\d|^\d\d$').hasMatch(text.text.toPlainText()))
            text.text.toPlainText(),
      ];

  test('every type of the theme builder says where what it shows comes from',
      () {
    expect(ThemeEngine.buildRegistry().registeredTypes.toSet(),
        _sections.keys.toSet());
  });

  for (final MapEntry(key: type, value: comes) in _sections.entries) {
    if (comes == _Comes.fromTheShop) {
      testWidgets('$type is asked for again after a while away, and stands',
          (tester) async {
        await show(tester, type);
        expect(shop.asked, 1, reason: 'the section has asked once');
        final before = words(tester);

        await comesBackAfter(tester, const Duration(minutes: 1));
        expect(shop.asked, 1, reason: 'what came a minute ago is still good');

        shop.isSlow = Completer<void>();
        await comesBackAfter(tester, const Duration(hours: 2));
        expect(shop.asked, 2);
        expect(words(tester), before,
            reason: 'nothing goes from the page while the shop is asked');

        shop.isOutOfReach = true;
        shop.isSlow!.complete();
        shop.isSlow = null;
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(words(tester), before,
            reason: 'nor where the shop does not answer');
        expect(shop.asked, 2, reason: 'and it is not asked without a pause');

        shop.isOutOfReach = false;
        await comesBackAfter(tester, const Duration(minutes: 1));
        expect(shop.asked, 3, reason: 'the next look asks again');
        await tester.pump(const Duration(seconds: 2));
        await leave(tester);
      });
    } else {
      testWidgets('$type comes with the page, which is asked about',
          (tester) async {
        await show(tester, type);
        await comesBackAfter(tester, const Duration(hours: 2));
        expect(shop.asked, 0,
            reason: 'a section that asks the shop belongs to the others');
        expect(shop.askedAboutThePage, 1);
        await leave(tester);
      });
    }
  }

  testWidgets(
      'a clock that is put back asks for a section once more and not without end',
      (tester) async {
    clock = clock.add(const Duration(hours: 1));
    await show(tester, 'product_slider');
    HowFresh.askAgain();
    clock = clock.subtract(const Duration(hours: 1));
    final before = shop.asked;
    for (var frame = 0; frame < 60; frame++) {
      tester.element(find.byType(SectionBoundary)).markNeedsBuild();
      await tester.pump(const Duration(milliseconds: 16));
      clock = clock.add(const Duration(milliseconds: 16));
    }
    expect(shop.asked - before, lessThanOrEqualTo(2));
    await leave(tester);
  });
}
