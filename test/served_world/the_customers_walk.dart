import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/address/screens/saved_address_list_screen.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/features/checkout/widgets/checkout_condition_checkbox.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' as app;

import 'a_customer.dart';

/// A customer opens the app in Saudi Arabia, moves to the Emirates, signs in and buys twice: on delivery and by card. Then the app is closed and
/// opened again. The app is the whole app, from its own `main()`, and the server is the platform; only the shop, the customer and the
/// provider's money are the test's (`tests/Feature/Storefront/TheCustomerAppsWorldIsServedTest.php` of the server's repository).
///
/// A computer walks it in `the_whole_app_buys_in_the_market_the_customer_chose_test.dart` and a phone in `integration_test/`.
Future<void> walkFromTheHomePageToTwoOrders(WidgetTester tester) async {
  final ACustomer customer = ACustomer(tester);

  await app.main();
  await customer.see(find.byType(DashBoardScreen));
  await customer.see(_homePageOf('SA'));
  _isReadFromTheRight(tester);

  RouterHelper.getSettingsRoute(action: RouteAction.push);
  await customer.tap(find.text(customer.words('choose_your_country')));
  await customer.tap(find.text(customer.words('storefront_name_ae')));
  await customer.tap(find.text(customer.words('select')));
  await customer.see(_homePageOf('AE'));
  expect(_homePageOf('SA'), findsNothing);
  _isReadFromTheRight(tester);

  RouterHelper.getLoginRoute(action: RouteAction.push);
  await customer.see(find.text(customer.words('login')));
  await customer.wait(1000);
  await customer.write(find.byType(TextField).at(0), _email);
  await customer.write(find.byType(TextField).at(1), _password);
  await customer.tap(find.text(customer.words('login')));
  // The address stands in the field it was typed into as well, so the sign-in is over when its page is.
  await customer.seeTheEndOf(find.byType(LoginScreen));
  await customer.see(find.text(_email));

  await _putInTheCart(customer);
  await _checkOut(customer, by: null);
  await customer.see(find.text('275.00 AED'));
  await customer.tap(find.text(customer.words('explore_more_items')));
  await customer.see(find.byType(DashBoardScreen));

  await _putInTheCart(customer);
  await _checkOut(customer, by: 'PayTabs');
  await customer.see(find.textContaining('#100002'));
  expect(find.text('275.00 AED'), findsNWidgets(2));
  expect(find.text(customer.words('confirmed')), findsOneWidget,
      reason: 'the card is paid');
  expect(find.text(customer.words('pending')), findsOneWidget,
      reason: 'the courier is still to be paid');
  _isReadFromTheRight(tester);

  await customer.tap(find.text(customer.words('explore_more_items')));
  await customer.see(_homePageOf('AE'));
  await customer.wait(8000); // the home page's last lists arrive
  await tester.pumpWidget(const SizedBox.shrink());
  // What a closed app loses, and what only the device keeps: everything but the storage. The router is one object for the life of the process.
  await di.sl.reset();
  StorefrontScope.publish(null);
  RouterHelper.goRoutes.go(RouterHelper.splashScreen);

  await app.main();
  await customer.see(find.byType(DashBoardScreen));
  await customer.see(_homePageOf('AE'));
  await customer.see(find.text(_email));
  expect(StorefrontScope.current, 'AE');
}

const String _email = 'customer-one@example.test';
const String _password = 'password-of-the-test';

/// The home page the server keeps for each market differs by one height, so the page on screen says whose it is.
Finder _homePageOf(String market) => find.byWidgetPredicate((Widget widget) =>
    widget is Container &&
    widget.constraints?.maxHeight ==
        const <String, double>{'SA': 41, 'AE': 42}[market]);

void _isReadFromTheRight(WidgetTester tester) => expect(
    Directionality.of(tester.element(find.byType(Scaffold).last)),
    TextDirection.rtl);

Future<void> _putInTheCart(ACustomer customer) async {
  await customer.hearItOut();
  RouterHelper.getProductDetailsRoute(
      action: RouteAction.push, productId: 2, slug: 'paracetamol-ae');
  await customer.tap(find.text(customer.words('add_to_cart')));
  await customer.see(find.text(customer.words('total_price')));
  await customer.tap(find.text(customer.words('add_to_cart')));
  await customer.see(find.text(customer.words('added_to_cart')));
  await customer.hearItOut();
}

/// From the cart to an order. Delivery costs 25 dirhams here, and the app has to ask for it before it lets the customer on.
Future<void> _checkOut(ACustomer customer, {required String? by}) async {
  RouterHelper.getCartScreenRoute(action: RouteAction.push);
  await customer.tap(find.text(customer.words('checkout')));
  await customer.tap(find.textContaining('Dubai delivery'));
  await customer.tap(find.text(customer.words('select')));
  await customer.see(find.text('275.00 AED'));
  await customer.tap(find.text(customer.words('checkout')));

  await customer.tap(_touchable(ShippingDetailsWidget));
  await customer.tap(find.descendant(
      of: find.byType(SavedAddressListScreen),
      matching: find.textContaining('Sheikh Zayed')));
  await customer.tap(_touchable(CheckoutConditionCheckBox));

  // Without a way of paying the app asks for one, with payment on delivery already chosen.
  await customer.tap(find.text(customer.words('proceed')));
  await customer.see(find.text(customer.words('choose_payment_method')));
  if (by != null) {
    await customer.tap(find.text(by));
  }
  await customer.tap(find.text(customer.words('save')));
  await customer.wait(1000);
  await customer.tap(find.text(customer.words('proceed')));
}

Finder _touchable(Type part) => find
    .descendant(of: find.byType(part), matching: find.byType(InkWell))
    .first;
