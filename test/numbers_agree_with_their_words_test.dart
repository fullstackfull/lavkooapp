import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/counted_words.dart';

import 'app_screen_harness.dart';

/// What an Arabic reader meets where a number, a telephone number or a chosen value stands beside words.
void main() {
  test('every language has every form of every counted noun', () {
    for (final language in ['ar', 'bn', 'en', 'es', 'hi']) {
      final words =
          jsonDecode(File('assets/language/$language.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final noun in ['items', 'pieces', 'ratings', 'orders', 'points']) {
        for (final form in ['one', 'two', 'few', 'many', 'hundred']) {
          expect(words['${noun}_$form'], isA<String>(),
              reason: '$language ${noun}_$form');
        }
      }
    }
  });

  Future<void> open(WidgetTester tester, Widget body) =>
      ScreenHarness.open(tester,
          locale: const Locale('ar'),
          screenSize: const Size(390, 800),
          screen: Scaffold(body: body));

  testWidgets('an Arabic count is written as Arabic counts', (tester) async {
    late BuildContext context;
    await open(tester, Builder(builder: (inside) {
      context = inside;
      return const SizedBox();
    }));

    expect([
      for (final count in [1, 2, 3, 10, 11, 98, 100, 102, 103, 230])
        countedWords(context, count, 'items')
    ], [
      'منتج واحد',
      'منتجان',
      '3 منتجات',
      '10 منتجات',
      '11 منتجًا',
      '98 منتجًا',
      '100 منتج',
      '102 منتج',
      '103 منتجات',
      '230 منتجًا',
    ]);
    expect(countedWords(context, 1200, 'items', written: '1.2K'), '1.2K منتج');
    expect([
      for (final count in [1, 2, 3, 98, 100])
        countedWords(context, count, 'points')
    ], [
      'نقطة واحدة',
      'نقطتان',
      '3 نقاط',
      '98 نقطة',
      '100 نقطة',
    ]);
  });

  testWidgets('a telephone number keeps its plus before it in Arabic',
      (tester) async {
    await open(
        tester,
        Column(children: [
          CustomTextFieldWidget(
              controller: TextEditingController(text: '+966500000000'),
              inputType: TextInputType.phone),
          CustomTextFieldWidget(
              controller: TextEditingController(text: 'اسم'),
              inputType: TextInputType.name),
        ]));

    final fields = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(fields.first.textDirection, TextDirection.ltr);
    expect(fields.first.textAlign, TextAlign.right);
    expect(fields.last.textDirection, isNull);
  });

  testWidgets('the arrow of a row stands at its end however short the value',
      (tester) async {
    await open(
        tester,
        Column(children: [
          for (final value in ['Arabic', 'المملكة العربية السعودية', null])
            LavkooRow(title: 'اختر اللغة', value: value, onTap: () {}),
        ]));

    final ends = [
      for (final arrow in find.byType(Icon).evaluate())
        tester.getTopLeft(find.byElementPredicate((one) => one == arrow)).dx
    ];
    expect(ends, hasLength(3));
    expect(ends.toSet(), hasLength(1));
  });
}
