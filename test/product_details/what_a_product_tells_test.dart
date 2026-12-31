import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/product_details/domain/models/told_fact.dart';
import 'package:syriapharmacy/features/product_details/widgets/what_it_tells.dart';

void main() {
  test('a server that does not know of the facts tells none', () {
    expect(ToldFact.listOf(null), isEmpty);
    expect(ToldFact.listOf('x'), isEmpty);
  });

  testWidgets('each fact stands by its name with its words or its answers',
      (tester) async {
    final facts = ToldFact.listOf([
      <String, dynamic>{
        'id': 1,
        'name': 'نوع البشرة',
        'kind': 'choices',
        'text': '',
        'choices': [
          {'id': 1, 'name': 'جافة'},
          {'id': 2, 'name': 'حساسة'}
        ]
      },
      <String, dynamic>{
        'id': 2,
        'name': 'Ingredients',
        'kind': 'words',
        'text': 'Aqua, Glycerin',
        'choices': <dynamic>[]
      },
    ]);

    await tester.pumpWidget(MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(child: WhatItTells(facts: facts)))));

    for (final said in [
      'نوع البشرة',
      'جافة',
      'حساسة',
      'Ingredients',
      'Aqua, Glycerin'
    ]) {
      expect(find.text(said), findsOneWidget);
    }
  });
}
