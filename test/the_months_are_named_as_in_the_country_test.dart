import 'dart:io';
import 'dart:ui' show PictureRecorder;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_calendar_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/tracking/screens/tracking_result_screen.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/utill/home_country.dart';

import 'a_shop_of_fakes.dart';
import 'app_screen_harness.dart';

const List<String> _ofTheGulf = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _ofTheLevant = <String>[
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

/// Tells its customer the hour an order was placed at.
class _Shop extends Fake implements OrderDetailsServiceInterface {
  @override
  Future<dynamic> getTrackOrderDetailsId(String orderId) async =>
      ApiResponseModel.withSuccess(Response<dynamic>(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'history': {
              'order_placed': {
                'status': true,
                'date_time': '2020-12-26 10:00:00'
              },
            },
          }));
}

/// Iraq and the countries of the Levant say كانون الأول where the Gulf says ديسمبر, and the app of one shop may sell in both.
void main() {
  void beIn(String home, {String? market}) {
    final before = HomeCountry.current;
    HomeCountry.current = HomeCountry(code: home, currency: before.currency);
    StorefrontScope.publish(market);
    addTearDown(() {
      HomeCountry.current = before;
      StorefrontScope.publish(null);
    });
  }

  Future<BuildContext> openAPage(WidgetTester tester,
      {String language = 'ar'}) async {
    const page = SizedBox();
    await ScreenHarness.open(tester,
        screen: const Scaffold(body: page), locale: Locale(language));

    return tester.element(find.byWidget(page));
  }

  List<String> theYear() => [
        for (var month = 1; month <= 12; month++)
          DateConverter.monthAndYearOf(DateTime(2020, month, 15)),
      ];

  for (final (countries, names) in [
    (['SA', 'AE', 'KW', 'BH', 'OM', 'QA', 'EG'], _ofTheGulf),
    (['IQ', 'SY', 'LB', 'JO', 'PS'], _ofTheLevant),
  ]) {
    for (final country in countries) {
      testWidgets('a shop of $country names its months as $country does',
          (tester) async {
        beIn(country);
        final page = await openAPage(tester);

        expect(theYear(), [for (final name in names) '$name 2020']);
        expect(DateConverter.estimatedDate(DateTime(2020, 12, 26)),
            '26 ${names.last} 2020');
        expect([
          for (var month = 1; month <= 12; month++)
            MaterialLocalizations.of(page)
                .formatMonthYear(DateTime(2020, month)),
        ], [
          for (final name in names) startsWith(name)
        ]);
      });
    }
  }

  testWidgets('English has one name for a month in every country',
      (tester) async {
    beIn('IQ');
    await openAPage(tester, language: 'en');

    expect(theYear().last, 'December 2020');
  });

  testWidgets(
      'a customer reads the names of the country whose shop they are in',
      (tester) async {
    beIn('IQ', market: 'SA');
    await openAPage(tester);
    expect(theYear().last, 'ديسمبر 2020');

    StorefrontScope.publish('IQ');
    expect(theYear().last, 'كانون الأول 2020');

    beIn('SA', market: 'IQ');
    expect(theYear().last, 'كانون الأول 2020');
  });

  testWidgets('both calendars of the app go by the same names', (tester) async {
    beIn('SY');
    final page = await openAPage(tester);

    showDatePicker(
        context: page,
        initialDate: DateTime(2020, 12, 26),
        firstDate: DateTime(2020),
        lastDate: DateTime(2020, 12, 31));
    await tester.pumpAndSettle();
    expect(find.textContaining('كانون الأول'), findsWidgets);
    expect(find.textContaining('ديسمبر'), findsNothing);

    // Left open, it lies over the other calendar and answers in its place.
    Navigator.of(page).pop();
    await tester.pumpAndSettle();

    await ScreenHarness.open(tester,
        screen: Scaffold(body: CustomCalendarWidget(onSubmit: (_) {})),
        locale: const Locale('ar'));
    final thisMonth = _ofTheLevant[DateTime.now().month - 1];
    // The calendar paints its heading, and a painter knows its words once it has painted: it is asked to paint once more, and then for them.
    const size = Size(300, 52);
    final headings = <String?>[];
    for (final paint in tester.widgetList<CustomPaint>(find.descendant(
        of: find.byType(CustomCalendarWidget),
        matching: find.byType(CustomPaint)))) {
      paint.painter?.paint(Canvas(PictureRecorder()), size);
      headings.addAll([
        for (final said in paint.painter?.semanticsBuilder?.call(size) ??
            const <CustomPainterSemantics>[])
          said.properties.label
      ]);
    }
    expect(headings, contains(startsWith(thisMonth)));
  });

  testWidgets('the page of an order in Iraq says كانون الأول', (tester) async {
    beIn('IQ');
    await ScreenHarness.open(tester,
        screen: const TrackingResultScreen(orderID: '7'),
        locale: const Locale('ar'),
        providers: [
          ChangeNotifierProvider(
              create: (_) => OrderDetailsController(
                  orderDetailsServiceInterface: _Shop())),
          ChangeNotifierProvider(
              create: (_) =>
                  AuthController(authServiceInterface: LooseAuthService())),
        ]);
    await tester.pumpAndSettle();

    expect(find.textContaining('26 كانون الأول'), findsOneWidget);
    expect(find.textContaining('ديسمبر'), findsNothing);
  });

  test('the app itself takes its words from where the months are named', () {
    final app = File('lib/main.dart').readAsStringSync();

    expect(app, contains('NamesOfTheMonths.delegate'));
    expect(app, isNot(contains('GlobalMaterialLocalizations')));
  });
}
