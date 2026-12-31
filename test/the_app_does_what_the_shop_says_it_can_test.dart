import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';

/// Which features the shop has on is the shop's to say, and an answer the app cannot read is the same as none.
void main() {
  bool isOnOnePage(dynamic config) =>
      Capabilities.fromConfig(config).has(Capabilities.orderOnOnePage);

  Map<String, dynamic> block(Object? version, {Object? customers}) => {
        'capabilities': {
          'version': version,
          'customers': customers ?? {'order_on_one_page': true},
          'sellers': {'seller_till': true},
        },
      };

  test('the block of the customers is read, and not the one of the sellers',
      () {
    final read = Capabilities.fromConfig(block(1));

    expect(read.has('order_on_one_page'), isTrue);
    expect(read.has('seller_till'), isFalse);
  });

  test('an older server says it in its list of features', () {
    expect(
        isOnOnePage({
          'features': {'order_on_one_page': true}
        }),
        isTrue);
  });

  test('the block has the last word where both are there', () {
    expect(
        isOnOnePage({
          'features': {'order_on_one_page': true},
          ...block(1, customers: {'order_on_one_page': false}),
        }),
        isFalse);
  });

  for (final (String what, Object? config) in [
    ('nothing', null),
    ('a list', const []),
    ('an answer without it', const <String, dynamic>{}),
    ('a block of a later shape', block(Capabilities.understood + 1)),
    ('a block without a version', block(null)),
    ('a word for a switch', block(1, customers: {'order_on_one_page': 'on'})),
  ]) {
    test('$what switches nothing on',
        () => expect(isOnOnePage(config), isFalse));
  }
}
