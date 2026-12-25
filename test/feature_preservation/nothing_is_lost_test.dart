import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'what_the_app_can_do.dart';

const String _here = 'test/feature_preservation';

Map<String, dynamic> _read(String name) =>
    json.decode(File('$_here/$name').readAsStringSync())
        as Map<String, dynamic>;

/// The app of `main` before it was given a new look can do everything `baseline.json` lists. A new look may move a button, never lose it: what is
/// listed there is either still within a customer's reach, or named in `on_purpose.json` with where it went.
void main() {
  final WhatTheAppCanDo now = WhatTheAppCanDo.of(Directory('lib'));
  final Map<String, dynamic> before = _read('baseline.json');
  final Map<String, dynamic> onPurpose = _read('on_purpose.json');

  List<String> lost() => [
        for (final feature in (before['features'] as Map).entries)
          for (final kind in (feature.value as Map).entries)
            for (final what in kind.value as List)
              if (!(now.byFeature[feature.key]?[kind.key]?.contains(what) ??
                  false))
                '${feature.key} ${kind.key} $what',
        for (final screen in (before['screens'] as Map).keys)
          if (!now.screens.containsKey(screen)) 'screen $screen',
      ];

  test('whatever a customer could do, they can still do', () {
    expect(lost().where((one) => !onPurpose.containsKey(one)), isEmpty);
  });

  test('what is said to be gone on purpose is gone, and says why', () {
    expect(onPurpose.keys.where((one) => !lost().contains(one)), isEmpty,
        reason: 'it is back: take it off the list');
    expect(
        onPurpose.values.where((why) => (why as String).length < 20), isEmpty);
  });

  test('the reading reads: it sees the kinds it is to hold', () {
    final Map features = before['features'] as Map;
    for (final kind in WhatTheAppCanDo.kinds.keys) {
      expect(
          features.values.where((one) => (one as Map).containsKey(kind)).length,
          greaterThan(5),
          reason: kind);
    }
    expect(before['screens'] as Map, hasLength(greaterThan(60)));
  });

  test('a button nobody can reach any more is a button that is gone', () {
    final Directory lib = Directory.systemTemp.createTempSync('lib');
    addTearDown(() => lib.deleteSync(recursive: true));
    final File page = File('${lib.path}/features/cart/screens/a_screen.dart')
      ..createSync(recursive: true);
    String app(String body) => '''
void main() => run(CartScreen());
class CartScreen { build(cartController) => $body; }
class Emptying { build(cartController) => cartController.removeAll(); }
''';
    page.writeAsStringSync(app('Emptying()'));
    expect(WhatTheAppCanDo.of(lib).byFeature['cart']!['does'], {'removeAll'});
    page.writeAsStringSync(app('Text()'));
    expect(WhatTheAppCanDo.of(lib).byFeature['cart'], isNull);
  });
}
