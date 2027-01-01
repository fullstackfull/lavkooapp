import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/checkout/widgets/plans_to_choose.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import 'app_screen_harness.dart';

/// No company gave any figure here.
class _Till implements CheckoutServiceInterface {
  @override
  Future<dynamic> plansOf(String way,
          {String? paymentSeen, String? addressId, String? couponCode}) async =>
      answered(<String, dynamic>{
        'plans': [
          for (final (int payments, String each) in [
            (4, '3,125.00'),
            (12, '1,105.50')
          ])
            <String, dynamic>{
              'chosen_by': 'P$payments~mark',
              'line':
                  '$payments دفعات، كل دفعة $each EGP، كل شهر، الأولى اليوم',
              'total': <String, dynamic>{'text': '13,266.00 EGP'},
              'fees_line': 'يشمل المجموع رسومًا قدرها 766.00 EGP',
              'valid_until_words': '3 يناير 2027',
              'terms_url': 'https://company.example/terms',
            }
        ]
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

void main() {
  for (final String language in <String>['ar', 'en']) {
    testWidgets(
        'the plans stand under their company on 320 points, in $language',
        (WidgetTester tester) async {
      final checkout = CheckoutController(checkoutServiceInterface: _Till());
      final company = PaymentMethods.fromJson(<String, dynamic>{
        'key_name': 'pay_later:zigzag',
        'additional_datas': <String, dynamic>{'gateway_title': 'زجزاج'},
        'kinds': ['pay_later'],
        'text': 'تدفع على أقساط بعد موافقة الشركة',
        'has_plans': true,
      });
      checkout.plansOfTheWay.lookAt(company, seen: 'EG:EGP:12500.00');
      await ScreenHarness.open(tester,
          screenSize: const Size(320, 760),
          locale: Locale(language),
          screen: Scaffold(
              body: SingleChildScrollView(
                  child: PaymentChoices(
                      online: [(0, company)],
                      chosenOnline: 0,
                      onOnline: (_, __) {},
                      underTheChosen: const PlansToChoose()))),
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<CheckoutController>.value(value: checkout)
          ]);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(LavkooChoice), findsNWidgets(3));
      expect(checkout.plansOfTheWay.chosen, isNull);
      await tester.tap(find.byType(LavkooChoice).at(1));
      await tester.pump(const Duration(milliseconds: 400));
      expect(checkout.plansOfTheWay.chosen?.chosenBy, 'P4~mark');
    });
  }
}
