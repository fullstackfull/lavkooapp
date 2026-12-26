import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/address/address_delivery_eligibility.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';

import 'app_screen_harness.dart';

/// J-14: an address this storefront cannot be sent a parcel at is refused with a clear message, and a visitor cannot order to one.
///
/// The server has answered `storefront_can_deliver` per saved address since A2-12, by the same rule the checkout refuses the order with
/// (`CheckoutAddressGuard`, `CrossBorderPolicy`), so the address book and the order cannot disagree. The app read neither: it offered every
/// saved address, the customer chose one, filled in a payment method and a coupon, and was refused at the end -- and the only thing that
/// said why was the 403 at the till.
///
/// The address list now also carries the REASON, translated by the server for the `lang` header every request carries, so the sentence a
/// customer reads on the address and the sentence they would read at the till are the same sentence and there is no app-side key to keep in
/// step.
///
/// **An unanswered question is not a refusal**, which is the half that keeps today's behaviour: a store with the cross-border engine off,
/// and any store too old to answer, send no such key, and the app offers every address exactly as it always did.
void main() {
  AddressModel addressFrom(Map<String, dynamic> json) =>
      AddressModel.fromJson(json);

  Map<String, dynamic> body({Object? canDeliver, Object? refusal}) =>
      <String, dynamic>{
        'id': 7,
        'contact_person_name': 'Sara',
        'address': 'King Fahd Rd 12',
        'city': 'Riyadh',
        'country': 'Saudi Arabia',
        if (canDeliver != null) 'storefront_can_deliver': canDeliver,
        if (refusal != null) 'storefront_delivery_refusal': refusal,
      };

  group('the rule', () {
    test('an unanswered question permits, and is not a refusal', () {
      const AddressDeliveryEligibility unanswered =
          AddressDeliveryEligibility(storefrontCanDeliver: null);

      expect(unanswered.isAnswered, isFalse);
      expect(unanswered.refuses, isFalse);
      expect(unanswered.permits(otherwiseEnabled: true), isTrue);
      expect(unanswered.refusalMessageKey, isNull);
    });

    test('a storefront that may deliver permits', () {
      const AddressDeliveryEligibility yes =
          AddressDeliveryEligibility(storefrontCanDeliver: true);

      expect(yes.isAnswered, isTrue);
      expect(yes.refuses, isFalse);
      expect(yes.permits(otherwiseEnabled: true), isTrue);
    });

    test(
        'a storefront that may not deliver refuses, and names the reason the server refuses with',
        () {
      const AddressDeliveryEligibility no =
          AddressDeliveryEligibility(storefrontCanDeliver: false);

      expect(no.refuses, isTrue);
      expect(no.permits(otherwiseEnabled: true), isFalse);
      expect(no.refusalMessageKey, 'shipping_destination_unknown');
    });

    test('the gate can only take permission away and can never give it', () {
      for (final bool? answer in <bool?>[null, true, false]) {
        expect(
            AddressDeliveryEligibility(storefrontCanDeliver: answer)
                .permits(otherwiseEnabled: false),
            isFalse,
            reason:
                'nothing the storefront says enables an action its caller had already disabled');
      }
    });
  });

  group('what the address is read as', () {
    test('both keys are read when the server sends them', () {
      final AddressModel address = addressFrom(body(
          canDeliver: false,
          refusal: 'This store does not sell to that country'));

      expect(address.storefrontCanDeliver, isFalse);
      expect(address.storefrontDeliveryRefusal,
          'This store does not sell to that country');
      expect(address.eligibility.refuses, isTrue);
    });

    test('an answer of yes carries no refusal, and the address is offered', () {
      final AddressModel address = addressFrom(body(canDeliver: true));

      expect(address.storefrontCanDeliver, isTrue);
      expect(address.storefrontDeliveryRefusal, isNull);
      expect(address.eligibility.permits(otherwiseEnabled: true), isTrue);
    });

    test(
        'an absent key is no answer at all, which is the engine-off store and every older one',
        () {
      final AddressModel address = addressFrom(body());

      expect(address.storefrontCanDeliver, isNull);
      expect(address.eligibility.isAnswered, isFalse);
      expect(address.eligibility.refuses, isFalse,
          reason:
              'refusing on a key that is not there would make every saved address undeliverable');
    });

    test(
        'a value that is not a boolean is no answer either, and never a refusal',
        () {
      for (final Object value in <Object>[
        'false',
        0,
        1,
        <String>[],
        <String, String>{}
      ]) {
        expect(
            addressFrom(body(canDeliver: value)).storefrontCanDeliver, isNull,
            reason: '$value is not an answer to a yes-or-no question');
        expect(
            addressFrom(body(canDeliver: value)).eligibility.refuses, isFalse);
      }
    });

    test('an empty reason is no reason, so a screen never draws a blank line',
        () {
      expect(
          addressFrom(body(canDeliver: false, refusal: '   '))
              .storefrontDeliveryRefusal,
          isNull);
    });

    test('the two keys are never sent back in a save body', () {
      final Map<String, dynamic> saved =
          addressFrom(body(canDeliver: false, refusal: 'no')).toJson();

      expect(saved.containsKey('storefront_can_deliver'), isFalse,
          reason:
              'a save body carrying them would ask the server to store its own judgement');
      expect(saved.containsKey('storefront_delivery_refusal'), isFalse);
      expect(saved['country'], 'Saudi Arabia',
          reason:
              'and the body is otherwise the one the server has always seen');
    });
  });

  group('the row of an address, built', () {
    Future<void> open(WidgetTester tester, Map<String, dynamic> json) =>
        ScreenHarness.open(tester,
            screen: Scaffold(
                body: AddressTypeWidget(
                    address: AddressModel.fromJson(json), onTap: () {})),
            customerOn: 'SA');

    testWidgets(
        'one that cannot be delivered to says so, in the server\'s own words',
        (WidgetTester tester) async {
      await open(
          tester, body(canDeliver: false, refusal: 'We do not deliver here.'));

      expect(find.text('King Fahd Rd 12'), findsOneWidget);
      expect(find.text('We do not deliver here.'), findsOneWidget);
    });

    testWidgets('one the server said nothing about says nothing of it',
        (WidgetTester tester) async {
      await open(tester, body());

      expect(find.text('King Fahd Rd 12'), findsOneWidget);
      expect(find.byType(AddressRefusal), findsNothing);
    });
  });

  group('by reading the source', () {
    /// The source with its `//` comments stripped and every run of whitespace flattened to one space.
    ///
    /// Flattened on purpose: `dart format` wraps at 80 columns and the style it picks depends on the package's language version, so an
    /// assertion written against one line break goes red the day the other style is used -- which says nothing about whether the screen
    /// still refuses to order to an address the storefront cannot deliver to.
    String codeOf(String path) => File(path)
        .readAsStringSync()
        .replaceAll(RegExp(r'//[^\n]*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(' .', '.');

    test(
        'choosing an address for the order is refused where this storefront cannot deliver to it',
        () {
      final String screen =
          codeOf('lib/features/address/screens/saved_address_list_screen.dart');

      expect(screen, contains('address.eligibility.refuses == true'));
      expect(screen, contains('address.storefrontDeliveryRefusal'));
      expect(screen.indexOf('eligibility.refuses == true'),
          lessThan(screen.indexOf('.setAddressIndex(index)')),
          reason: 'the question comes before the choice');
      // What it used to do: set the index unconditionally and pop.
      expect(
          screen,
          isNot(contains(
              'onTap: () { Provider.of<CheckoutController>(context, listen: false).setAddressIndex(index);')),
          reason:
              'the unconditional choice that walked the customer into the refusal');
    });

    test(
        'the order is not attempted to an address this storefront cannot deliver to',
        () {
      final String controller =
          codeOf('lib/features/checkout/controllers/checkout_controller.dart');
      final String screen =
          codeOf('lib/features/checkout/screens/checkout_screen.dart');

      expect(controller, contains('String? get deliveryAddressRefusal'));
      expect(controller, contains('chosen?.eligibility.refuses == true'));
      expect(screen, contains('orderProvider.deliveryAddressRefusal != null'));
    });

    test('the refusal sentence is never written by this app', () {
      for (final String path in <String>[
        'lib/features/address/screens/saved_address_list_screen.dart',
        'lib/features/address/widgets/address_type_widget.dart',
        'lib/features/checkout/controllers/checkout_controller.dart',
      ]) {
        expect(codeOf(path),
            isNot(contains("getTranslated('shipping_destination_unknown'")),
            reason:
                'the sentence is the server\'s, which is why it reads in Arabic without a native reader approving a new string');
      }
    });
  });
}
