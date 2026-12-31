import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/location/map_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const phone = MethodChannel('com.lavkoo.app/map');

  void carries(Future<Object?>? Function(MethodCall)? answer) {
    MapKey.askAgain();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(phone, answer);
  }

  tearDown(() => carries(null));

  test('a build without a key of its own shows no map', () async {
    for (final key in [null, '', ' ', 'YOUR_MAP_KEY_HERE']) {
      carries((_) async => key);
      expect(await MapKey.isThere(), isFalse, reason: '$key');
    }
  });

  test('one with a key does', () async {
    carries((_) async => 'a-key-of-the-owner');
    expect(await MapKey.isThere(), isTrue);
  });

  test('a phone that does not tell goes by what the shop says', () async {
    carries(null);
    expect(await MapKey.isThere(), isTrue);
  });
}
