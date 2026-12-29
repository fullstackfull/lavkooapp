import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/helper/payment_method_words.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import 'worn.dart';

void main() {
  setUpAll(readTheAppsLetters);

  test('the words a customer meets on the way to an order', () {
    expect(<String, String>{
      for (final String key in <String>[
        'home', 'categories', 'wishList', 'cart', 'my_account', 'checkout',
        'proceed_to_checkout', 'track_order', 'TRACK_ORDER',
        'cash_on_delivery', 'brands', 'add_to_cart', 'buy_now' //
      ])
        key: words('ar', key),
    }, <String, String>{
      'home': 'الرئيسية',
      'categories': 'الأقسام',
      'wishList': 'المفضلة',
      'cart': 'السلة',
      'my_account': 'حسابي',
      'checkout': 'إتمام الشراء',
      'proceed_to_checkout': 'إتمام الشراء',
      'track_order': 'تتبّع الطلب',
      'TRACK_ORDER': 'تتبّع الطلب',
      'cash_on_delivery': 'الدفع عند الاستلام',
      'brands': 'العلامات التجارية',
      'add_to_cart': 'أضف إلى السلة',
      'buy_now': 'اشترِ الآن',
    });
  });

  testWidgets('the way an order was paid is said in the customer\'s language',
      (WidgetTester tester) async {
    late BuildContext page;
    await tester.pumpWidget(wearing(lookOf(), Builder(builder: (context) {
      page = context;
      return const SizedBox();
    }), language: 'ar'));
    await tester.pump();

    expect(paymentMethodWords(page, 'cash_on_delivery'), 'الدفع عند الاستلام');
    expect(paymentMethodWords(page, 'pay_by_a_new_way'), 'Pay by a new way');
  });

  testWidgets(
      'a saving keeps its sign before the number, and a name without a line above it stands under its photo',
      (WidgetTester tester) async {
    Widget card(String meta) => SizedBox(
          width: 180,
          child: LavkooProductCard(
            look: lookOf(),
            heroTag: meta,
            photoKey: GlobalKey(),
            photo: '',
            name: 'لوشن يومي للجسم',
            meta: meta,
            price: 'SAR 66',
            badge: ('−15%', BadgeRole.saving),
            heart: const SizedBox(),
            onTap: () {},
          ),
        );
    await tester.pumpWidget(wearing(
        lookOf(),
        SingleChildScrollView(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[card(''), card('العلامة')])),
        language: 'ar'));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.widget<Text>(find.text('−15%').first).textDirection,
        TextDirection.ltr);
    final Finder names = find.text('لوشن يومي للجسم');
    final Finder prices = find.text('SAR 66');
    expect(tester.getTopLeft(names.first).dy,
        lessThan(tester.getTopLeft(names.last).dy - 10));
    expect(
        tester.getTopLeft(prices.first).dy, tester.getTopLeft(prices.last).dy);
  });

  for (final (double width, double textScale, int columns)
      in <(double, double, int)>[(320, 1.3, 3), (390, 1, 4), (390, 1.3, 4)]) {
    testWidgets(
        'no category is cut in the middle of a word at $width, text $textScale',
        (WidgetTester tester) async {
      late int drawn;
      await tester.pumpWidget(wearing(lookOf(), Builder(builder: (context) {
        drawn = columnsThatHoldWholeWords(
          context,
          names: const <String>['الاستحمام والجسم', 'العناية الشخصية'],
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(fontWeight: FontWeight.w600),
          columns: 4,
          tileWidth: (int columns) =>
              (width - 32 - 10 * (columns - 1)) / columns,
        );
        return const SizedBox();
      }), language: 'ar', textScale: textScale));

      expect(drawn, columns);
    });
  }

  for (final String language in <String>['ar', 'en']) {
    testWidgets('no word of the bar touches its neighbour in $language',
        (WidgetTester tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(640, 1400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(wearing(
          lookOf(),
          Align(
            alignment: Alignment.bottomCenter,
            child: LavkooNavBar(
              look: lookOf(),
              currentIndex: 0,
              onTap: (_) {},
              screens: <NavigationModel>[
                for (final String name in <String>[
                  'home',
                  'categories',
                  'wishList',
                  'more'
                ])
                  NavigationModel(
                      name: name, icon: '', screen: const SizedBox()),
              ],
            ),
          ),
          language: language,
          textScale: 1.3));
      await tester.pump(const Duration(seconds: 1));

      for (final String name in <String>[
        'home',
        'categories',
        'tab_search',
        'wishList',
        'more'
      ]) {
        final Finder written = find.text(words(language, name));
        final Rect word = tester.getRect(written);
        final Rect place = tester.getRect(
            find.ancestor(of: written, matching: find.byType(InkResponse)));
        expect(word.left - place.left, greaterThanOrEqualTo(4), reason: name);
        expect(place.right - word.right, greaterThanOrEqualTo(4), reason: name);
      }
    });
  }

  testWidgets('the number of an order keeps its sign before its figures',
      (tester) async {
    for (final (language, written) in const [
      ('ar', '\u2068#4217\u2069'),
      ('en', '#4217'),
    ]) {
      await tester.pumpWidget(wearing(
          lookOf(), Builder(builder: (page) => Text(numbered(page, 4217))),
          language: language));
      await tester.pumpAndSettle();
      expect(find.text(written), findsOneWidget, reason: language);
    }
  });
}
