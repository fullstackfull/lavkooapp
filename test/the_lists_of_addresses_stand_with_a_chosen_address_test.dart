import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/address/screens/saved_address_list_screen.dart';
import 'package:syriapharmacy/features/address/screens/saved_billing_address_list_screen.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';

import 'app_screen_harness.dart';

class _Checkout implements CheckoutServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Addresses extends Fake implements AddressServiceInterface {
  @override
  Future<dynamic> getList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async =>
      <AddressModel>[
        AddressModel(id: 11, address: 'First street', city: 'Kuwait'),
        AddressModel(id: 12, address: 'Second street', city: 'Kuwait'),
      ];
}

/// The chosen address is looked up in the customer's own list, which is another controller's. Asking it inside a selection stopped the page.
void main() {
  for (final (String name, Widget screen) in <(String, Widget)>[
    ('of delivery', const SavedAddressListScreen()),
    ('of the bill', const SavedBillingAddressListScreen()),
  ]) {
    testWidgets('the list $name follows the choice of the customer',
        (tester) async {
      final checkout =
          CheckoutController(checkoutServiceInterface: _Checkout());
      await ScreenHarness.open(tester, screen: screen, providers: [
        ChangeNotifierProvider<CheckoutController>.value(value: checkout),
        ChangeNotifierProvider<AddressController>(
            create: (_) =>
                AddressController(addressServiceInterface: _Addresses())),
      ]);
      await tester.pumpAndSettle();
      expect(find.textContaining('Second street'), findsWidgets);

      checkout.setAddressIndex(1);
      checkout.setBillingAddressIndex(1);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(checkout.addressIndex, 1);
      expect(checkout.billingAddressIndex, 1);
    });
  }
}
