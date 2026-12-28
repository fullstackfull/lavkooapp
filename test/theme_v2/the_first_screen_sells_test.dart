import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_small_product.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/home/widgets/lavkoo_home_header.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

class _Addresses extends Fake implements AddressServiceInterface {}

/// A shop whose home is made of [home].
class _AHome extends FakeThemeService {
  _AHome(this.home, {this.header = const [], this.isSoldOut = false});

  final List<Map<String, dynamic>> home;
  final List<Map<String, dynamic>> header;
  final bool isSoldOut;

  @override
  Future<ThemeRevision> getRevision() async => const ThemeRevision(
      revision: 1, checksum: 'c', schemaVersion: 1, engineVersion: 1);

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
          {String page = 'home', String? knownChecksum}) async =>
      ApiResponseModel.withSuccess(ThemePayload.fromJson({
        'page': page,
        'revision': 1,
        'checksum': page,
        'schema_version': 1,
        'engine_version': 1,
        'sections': page == 'home' ? home : header,
      }));

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) async {
    final answer = await super.getSectionData(source);
    if (answer.response?.data case {'products': final List products}) {
      for (final product in products.cast<Map<String, dynamic>>()) {
        product['product_type'] = 'physical';
        if (isSoldOut) product['current_stock'] = 0;
      }
    }
    return answer;
  }
}

/// The page a customer opens the app on has something to buy before it is scrolled, whatever its merchant put on it first: a photograph, a
/// name and a price, with the way to the search over them and the bar under them.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  const clock = 47.0;
  const hand = 34.0;
  final lead = aSection('promotional_banner',
      settings: {'title': null, 'subtitle': null, 'eyebrow': null})
    ..['blocks'] = const []
    ..['cards'] = [
      {'title': 'هدايا العيد السعودية'}
    ];
  final categories = aSection('category_grid')..['id'] = 2;
  final products = aSection('product_slider')..['id'] = 3;
  final header = [
    for (final (id, type) in const [
      (4, 'announcement_bar'),
      (5, 'announcement_bar'),
      (6, 'product_signs')
    ])
      aSection(type)
        ..['id'] = id
        ..['uuid'] = '$id',
  ];

  Future<void> open(WidgetTester tester, _AHome shop, Size screen,
      {String language = 'ar'}) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(dynamicThemeServiceInterface: shop),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider(
            create: (_) =>
                AddressController(addressServiceInterface: _Addresses())),
      ],
      child: wearing(
        lookOf(),
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: clock, bottom: hand)),
            child: CustomScrollView(slivers: [
              LavkooHomeHeader(look: lookOf()),
              const SliverToBoxAdapter(child: DynamicHomeSections()),
            ]),
          ),
        ),
        language: language,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (screen, language, above) in [
    for (final screen in const [Size(390, 844), Size(360, 740)])
      for (final language in const ['ar', 'en'])
        for (final above in [const <Map<String, dynamic>>[], header])
          (screen, language, above),
  ]) {
    testWidgets(
        'on ${screen.width.round()} by ${screen.height.round()} in $language'
        '${above.isEmpty ? '' : ' under two announcements'}', (tester) async {
      await open(
          tester, _AHome([lead, categories, products], header: above), screen,
          language: language);

      final seen = Rect.fromLTRB(
          0, clock, screen.width, screen.height - hand - LavkooNavBar.height);
      final first = find.byType(LavkooSmallProduct).first;
      for (final part in [
        find.byIcon(Icons.search_rounded).first,
        find.descendant(of: first, matching: find.byType(LavkooName)),
        find.descendant(of: first, matching: find.textContaining('1,500')),
      ]) {
        final place = tester.getRect(part);
        expect(seen.contains(place.topLeft) && seen.contains(place.bottomRight),
            isTrue,
            reason: '$place in $seen');
      }
      expect(tester.getRect(find.byType(LavkooLeadingPicture)).bottom,
          lessThan(screen.height * 2 / 3));
      await leave(tester);
    });
  }

  testWidgets('and what stands right under its first part is not shown twice',
      (tester) async {
    await open(tester, _AHome([lead, products]), const Size(390, 844));
    expect(find.text('Product 1'), findsOneWidget);
    expect(find.byType(LavkooSmallProduct), findsNothing);
    await leave(tester);
  });

  testWidgets('and what nobody can buy is not on it', (tester) async {
    await open(tester, _AHome([lead, categories, products], isSoldOut: true),
        const Size(390, 844));
    expect(find.byType(LavkooSmallProduct), findsNothing);
    expect(tester.widget<LavkooLead>(find.byType(LavkooLead)).foot, 0);
    await leave(tester);
  });
}
