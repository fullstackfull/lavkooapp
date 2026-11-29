import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_gateways.dart';

/// J-09.4: only the gateways the current storefront may offer reach the screens that offer them.
///
/// `/api/v1/config` answers the GLOBAL `payment_methods` and, beside it, `storefront_payment_methods` -- the same list with the part the
/// market settles applied: a country rule, the market's currency against the gateway's own list, and whether the merchant's account with
/// that provider has been confirmed live in that market. The app offered the global one everywhere, so a customer on a market whose
/// merchant account the platform already knew it could not collect through was shown that gateway, picked it, and was refused afterwards.
///
/// Storefronts are a build flag (`--dart-define=GCC_STOREFRONTS_ENABLED=true`), so the narrowing cases run in a build that has it on and
/// the pins of today's behaviour run in the default build. The rule itself is a pure class and is tested in both.
///
///   flutter test test/storefront_payment_methods_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/storefront_payment_methods_test.dart
void main() {
  group('the rule', () {
    test(
        'a build with storefronts off offers the global list, whatever the market answered',
        () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: false,
        global: <String>['paymob', 'myfatoorah'],
        ofTheStorefront: <String>['myfatoorah'],
      );

      expect(gateways.offered, <String>['paymob', 'myfatoorah']);
      expect(gateways.narrowed, isFalse);
    });

    test('with storefronts on the market\'s own list is what is offered', () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: true,
        global: <String>['paymob', 'myfatoorah'],
        ofTheStorefront: <String>['myfatoorah'],
      );

      expect(gateways.offered, <String>['myfatoorah']);
      expect(gateways.narrowed, isTrue);
    });

    test('a shop that answers no such key leaves the global list standing', () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: true,
        global: <String>['paymob', 'myfatoorah'],
        ofTheStorefront: null,
      );

      expect(gateways.offered, <String>['paymob', 'myfatoorah'],
          reason:
              'narrowing on a key that is not there would hide every gateway on an older store');
      expect(gateways.narrowed, isFalse);
    });

    test(
        'an empty market list is an answer and not a missing one: no gateway is offered',
        () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: true,
        global: <String>['paymob'],
        ofTheStorefront: <String>[],
      );

      expect(gateways.offered, isEmpty);
      expect(gateways.narrowed, isTrue);
      expect(gateways.offersNoGateway, isTrue);
    });

    test('a market with a gateway does not read as offering none', () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: true,
        global: <String>['paymob'],
        ofTheStorefront: <String>['paymob'],
      );

      expect(gateways.offersNoGateway, isFalse);
    });

    test('a shop that answers neither list offers nothing rather than throwing',
        () {
      const StorefrontGateways<String> gateways = StorefrontGateways<String>(
        storefrontsEnabled: true,
        global: null,
        ofTheStorefront: null,
      );

      expect(gateways.offered, isNull);
      expect(gateways.offersNoGateway, isTrue);
    });
  });

  group('what the config answer is read as', () {
    test('both lists are parsed, and an absent market list stays null', () {
      final ConfigModel both = ConfigModel.fromJson(_config(
        global: <String>['paymob', 'myfatoorah', 'tabby'],
        ofTheStorefront: <String>['myfatoorah'],
      ));
      final ConfigModel globalOnly =
          ConfigModel.fromJson(_config(global: <String>['paymob']));

      expect(_keysOf(both.paymentMethods),
          <String>['paymob', 'myfatoorah', 'tabby']);
      expect(_keysOf(both.storefrontPaymentMethods), <String>['myfatoorah']);
      expect(globalOnly.storefrontPaymentMethods, isNull,
          reason: 'an absent key is not an empty list');
      expect(_keysOf(globalOnly.paymentMethods), <String>['paymob']);
    });

    test(
        'an empty market list parses as an empty list and not as an absent one',
        () {
      final ConfigModel config = ConfigModel.fromJson(
          _config(global: <String>['paymob'], ofTheStorefront: <String>[]));

      expect(config.storefrontPaymentMethods, isNotNull);
      expect(config.storefrontPaymentMethods, isEmpty);
    });
  });

  group('the build as it ships', () {
    test(
        'the global list is offered even when the market answered a narrower one',
        () {
      final ConfigModel config = ConfigModel.fromJson(_config(
        global: <String>['paymob', 'myfatoorah'],
        ofTheStorefront: <String>['myfatoorah'],
      ));

      expect(_keysOf(config.offeredPaymentMethods),
          <String>['paymob', 'myfatoorah'],
          reason:
              'the build that ships has storefronts off and offers what it always offered');
      expect(config.gateways.narrowed, isFalse);
    }, skip: StorefrontConfig.enabled);
  });

  group('the build with storefronts on', () {
    test('only the gateways of the current storefront are offered', () {
      final ConfigModel config = ConfigModel.fromJson(_config(
        global: <String>['paymob', 'myfatoorah', 'tabby'],
        ofTheStorefront: <String>['myfatoorah'],
      ));

      expect(_keysOf(config.offeredPaymentMethods), <String>['myfatoorah']);
      expect(config.gateways.narrowed, isTrue);
    }, skip: !StorefrontConfig.enabled);

    test('a market that may take no payment at all offers no gateway', () {
      final ConfigModel config = ConfigModel.fromJson(
          _config(global: <String>['paymob'], ofTheStorefront: <String>[]));

      expect(config.offeredPaymentMethods, isEmpty);
      expect(config.gateways.offersNoGateway, isTrue);
    }, skip: !StorefrontConfig.enabled);

    test(
        'a shop too old to answer the question has every gateway offered, exactly as today',
        () {
      final ConfigModel config = ConfigModel.fromJson(
          _config(global: <String>['paymob', 'myfatoorah']));

      expect(_keysOf(config.offeredPaymentMethods),
          <String>['paymob', 'myfatoorah']);
    }, skip: !StorefrontConfig.enabled);
  });

  /// **Every screen that offers a gateway reads one list.** The checkout keeps the customer's choice as an INDEX into the list it drew
  /// (`orderProvider.paymentMethodIndex`), so one screen reading the narrowed list while another read the global one would start a payment
  /// through a gateway the customer did not pick. A new reader has to be added here on purpose, with the reason.
  test('only the listed files read the global payment method list', () {
    const Map<String, String> readers = {
      'lib/features/splash/domain/models/config_model.dart':
          'where both lists are kept and the rule is asked',
      'lib/features/splash/controllers/splash_controller.dart':
          'the checkout re-reads the payment options, both lists together',
    };

    final List<String> found = <String>[];

    for (final FileSystemEntity entity
        in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }

      final bool reads = entity
          .readAsLinesSync()
          .where((String line) => !line.trimLeft().startsWith('//'))
          .any((String line) => line.contains('.paymentMethods'));
      if (reads) {
        found.add(entity.path.replaceAll(r'\', '/'));
      }
    }

    found.sort();

    expect(found, readers.keys.toList()..sort(),
        reason:
            'a file reading paymentMethods offers gateways this storefront may not take a payment through; read '
            'offeredPaymentMethods, or add it to the list with the reason');
  });
}

Map<String, dynamic> _config(
        {required List<String> global, List<String>? ofTheStorefront}) =>
    <String, dynamic>{
      'payment_methods': global.map(_gateway).toList(),
      if (ofTheStorefront != null)
        'storefront_payment_methods': ofTheStorefront.map(_gateway).toList(),
    };

Map<String, dynamic> _gateway(String keyName) => <String, dynamic>{
      'key_name': keyName,
      'additional_datas': <String, dynamic>{
        'gateway_title': keyName,
        'gateway_image': '$keyName.png'
      },
    };

List<String>? _keysOf(List<PaymentMethods>? methods) =>
    methods?.map((PaymentMethods method) => method.keyName ?? '').toList();
