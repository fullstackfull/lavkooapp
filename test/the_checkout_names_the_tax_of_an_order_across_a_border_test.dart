import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_tax_note_widget.dart';
import 'package:syriapharmacy/features/shipping/order_tax.dart';

/// H-189: the tax of an order that crosses a border is named before the customer pays, in the words the shop sends, and no other order
/// gains a line.
void main() {
  const Map<String, Object?> answer = <String, Object?>{
    'customs_duty': null,
    'order_tax': <String, Object?>{
      'country': 'SA',
      'company': 'Lavkoo Saudi Company',
      'included': false,
      'rates': <Object?>[
        <String, Object?>{'name': 'VAT', 'rate': 15},
      ],
      'confirmed': false,
      'route': 'SA:KW',
      'rates_in_words': 'VAT 15%',
      'standing': 'This tax is added to the prices.',
      'sold_from': 'Sold from: Saudi Arabia (Lavkoo Saudi Company)',
      'notice': 'Not confirmed yet.',
    },
  };

  Future<List<String>> whatIsWritten(WidgetTester tester, OrderTax? tax) async {
    await tester.pumpWidget(ChangeNotifierProvider<CheckoutController>.value(
      value: _Checkout(tax),
      child: const MaterialApp(home: Scaffold(body: OrderTaxNoteWidget())),
    ));

    return tester
        .widgetList<Text>(find.byType(Text))
        .map((Text text) => text.data ?? '')
        .toList();
  }

  testWidgets(
      'the name, how it stands to the prices, the seller and the notice are the shop\'s own words',
      (WidgetTester tester) async {
    expect(await whatIsWritten(tester, OrderTax.fromBody(answer)), <String>[
      'VAT 15%',
      'This tax is added to the prices.',
      'Sold from: Saudi Arabia (Lavkoo Saudi Company)',
      'Not confirmed yet.',
    ]);
  });

  testWidgets('a confirmed route without a tax says only that',
      (WidgetTester tester) async {
    final OrderTax? tax = OrderTax.fromBody(<String, Object?>{
      'order_tax': <String, Object?>{
        'rates_in_words': '',
        'standing': 'No tax is charged on this order.',
        'sold_from': null,
        'notice': null
      },
    });

    expect(await whatIsWritten(tester, tax),
        <String>['No tax is charged on this order.']);
  });

  testWidgets('any other order gains no line', (WidgetTester tester) async {
    expect(await whatIsWritten(tester, null), isEmpty);
  });

  test(
      'a server that says nothing of a tax, or something unreadable, leaves nothing to show',
      () {
    for (final Object? body in <Object?>[
      null,
      'not a map',
      <String, Object?>{'customs_duty': null},
      <String, Object?>{'order_tax': null},
      <String, Object?>{'order_tax': 'VAT'},
      <String, Object?>{
        'order_tax': <String, Object?>{'rates_in_words': 'VAT 15%'}
      },
    ]) {
      expect(OrderTax.fromBody(body), isNull);
    }
  });
}

class _Checkout extends ChangeNotifier implements CheckoutController {
  _Checkout(this.orderTax);

  @override
  final OrderTax? orderTax;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
