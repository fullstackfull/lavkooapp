import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/address/screens/saved_address_list_screen.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/features/checkout/widgets/checkout_condition_checkbox.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/dashboard/screens/dashboard_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/order/screens/order_screen.dart';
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
  customer.listenToTheApp();
  await customer.see(find.byType(DashBoardScreen));
  await customer.see(homePageOf('SA'));
  isReadFromTheRight(tester);

  await moveToTheEmirates(customer);
  expect(homePageOf('SA'), findsNothing);
  isReadFromTheRight(tester);

  await signIn(customer);

  await putInTheCart(customer);
  await checkOut(customer, by: null);
  await customer.see(find.text('275.00 AED'));
  await customer.tap(find.text(customer.words('explore_more_items')));
  await customer.see(find.byType(DashBoardScreen));

  await putInTheCart(customer);
  await checkOut(customer, by: 'PayTabs');
  // The thanks name the order that was placed just now and no other.
  await customer.see(find.textContaining('#100002'));
  await customer.see(find.text('275.00 AED'));

  RouterHelper.getOrderScreenRoute(action: RouteAction.push);
  await customer.see(find.text(customer.words('confirmed')));
  // On a slow phone the thanks still stand beneath the page that comes in, with the sum of their own order.
  expect(
      find.descendant(
          of: find.byType(OrderScreen), matching: find.text('275.00 AED')),
      findsNWidgets(2));
  expect(find.text(customer.words('confirmed')), findsOneWidget,
      reason: 'the card is paid');
  expect(find.text(customer.words('pending')), findsOneWidget,
      reason: 'the courier is still to be paid');
  isReadFromTheRight(tester);
  await customer.goBack();

  await customer.tap(find.text(customer.words('explore_more_items')));
  await customer.see(homePageOf('AE'));
  await customer.hearTheServerOut();
  await tester.pumpWidget(const SizedBox.shrink());
  // What a closed app loses, and what only the device keeps: everything but the storage. The router is one object for the life of the process.
  await di.sl.reset();
  StorefrontScope.publish(null);
  RouterHelper.goRoutes.go(RouterHelper.splashScreen);

  await app.main();
  customer.listenToTheApp();
  await customer.see(find.byType(DashBoardScreen));
  await customer.see(homePageOf('AE'));
  await customer.see(find.text(_email));
  expect(StorefrontScope.current, 'AE');
  await customer.hearTheServerOut();
}

Future<void> moveToTheEmirates(ACustomer customer) async {
  RouterHelper.getSettingsRoute(action: RouteAction.push);
  await customer.tap(find.text(customer.words('choose_your_country')));
  await customer.tap(find.text(customer.words('storefront_name_ae')));
  await customer.tap(find.text(customer.words('select')));
  await customer.see(homePageOf('AE'));
}

Future<void> signIn(ACustomer customer) async {
  RouterHelper.getLoginRoute(action: RouteAction.push);
  // The page before this one names the sign-in too, and a slow phone still shows it for a while.
  final Finder fields = find.descendant(
      of: find.byType(LoginScreen), matching: find.byType(TextField));
  await customer.see(fields);
  await customer.wait(1000);
  await customer.write(fields, _email);
  await customer.write(fields, _password, at: 1);
  await customer.tap(find.text(customer.words('login')));
  // The address stands in the field it was typed into as well, so the sign-in is over when its page is.
  await customer.seeTheEndOf(find.byType(LoginScreen));
  await customer.see(find.text(_email));
}

/// Told what is on screen now, for a walk that looks at it as well.
typedef Seen = Future<void> Function(String what);

Future<void> _unseen(String _) async {}

const String _email = 'customer-one@example.test';
const String _password = 'password-of-the-test';

/// The home page the server keeps for each market is one empty section, and its height says whose it is. A round button is as high as one of
/// them, so only the sections of the home page are asked.
Finder homePageOf(String market) => find.descendant(
    of: find.byType(DynamicHomeSections),
    matching: find.byWidgetPredicate((Widget widget) =>
        widget is Container &&
        widget.child == null &&
        widget.constraints?.maxHeight ==
            const <String, double>{'SA': 41, 'AE': 42}[market]));

void isReadFromTheRight(WidgetTester tester) => expect(
    Directionality.of(tester.element(find.byType(Scaffold).last)),
    TextDirection.rtl);

Future<void> putInTheCart(ACustomer customer, {Seen seen = _unseen}) async {
  await customer.hearItOut();
  RouterHelper.getProductDetailsRoute(
      action: RouteAction.push, productId: 2, slug: 'paracetamol-ae');
  await customer.see(find.text(customer.words('add_to_cart')));
  await seen('product');
  await customer.tap(find.text(customer.words('add_to_cart')));
  await customer.see(find.text(customer.words('added_to_cart')));
  await customer.hearItOut();
}

/// From the cart to an order. Delivery costs 25 dirhams here, and the app has to ask for it before it lets the customer on.
Future<void> checkOut(ACustomer customer,
    {required String? by, Seen seen = _unseen}) async {
  RouterHelper.getCartScreenRoute(action: RouteAction.push);
  await customer.see(find.text(customer.words('checkout')));
  await seen('cart');
  await customer.tap(find.text(customer.words('checkout')));
  await customer.tap(find.textContaining('Dubai delivery'));
  await customer.tap(find.text(customer.words('select')));
  await customer.see(find.text('275.00 AED'));
  await customer.tap(find.text(customer.words('checkout')));

  await customer.tap(_touchable(ShippingDetailsWidget), at: 0);
  await customer.tap(find.descendant(
      of: find.byType(SavedAddressListScreen),
      matching: find.textContaining('Sheikh Zayed')));
  await customer.tap(_touchable(CheckoutConditionCheckBox), at: 0);
  await seen('checkout');

  // Without a way of paying the app asks for one, with payment on delivery already chosen.
  await customer.tap(find.text(customer.words('proceed')));
  await customer.see(find.text(customer.words('choose_payment_method')));
  await seen('payment');
  if (by != null) {
    await customer.tap(find.text(by));
  }
  await customer.tap(find.text(customer.words('save')));
  await customer.wait(1000);
  await customer.tap(find.text(customer.words('proceed')));
}

Finder _touchable(Type part) =>
    find.descendant(of: find.byType(part), matching: find.byType(InkWell));
