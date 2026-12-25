import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'what_the_app_can_do.dart';

const String _here = 'test/feature_preservation';

Map<String, dynamic> _read(String name) =>
    json.decode(File('$_here/$name').readAsStringSync())
        as Map<String, dynamic>;

/// The app of `main`, before it was given a new look, can do everything `baseline.json` lists. A new look may move a thing, never lose it: what
/// is listed there is still in its own part of the app, or `moved.json` says in which other part it is now, or `on_purpose.json` says why it is
/// nowhere. Both lists are exact: what came back is taken off them.
void main() {
  final WhatTheAppCanDo now = WhatTheAppCanDo.of(Directory('lib'));
  final Map<String, dynamic> before = _read('baseline.json');
  final Map<String, dynamic> moved = _read('moved.json');
  final Map<String, dynamic> onPurpose = _read('on_purpose.json');

  final Map<String, List<String>> notInItsPlace = {
    for (final feature in (before['features'] as Map).entries)
      for (final kind in (feature.value as Map).entries)
        for (final what in (kind.value as List).cast<String>())
          if (!now.has(feature.key as String, kind.key as String, what))
            '${feature.key} ${kind.key} $what':
                now.elsewhere(kind.key as String, what),
    for (final screen in (before['screens'] as Map).keys)
      if (!now.screens.containsKey(screen)) 'screen $screen': const [],
  };

  test('whatever a customer could do, they can still do', () {
    expect(
        [
          for (final MapEntry(key: one, value: places) in notInItsPlace.entries)
            if (places.isEmpty && !onPurpose.containsKey(one)) one,
        ].join('\n'),
        isEmpty);
  });

  test('what is somewhere else now is written down with where', () {
    expect(
        [
          for (final MapEntry(key: one, value: places) in notInItsPlace.entries)
            if (places.isNotEmpty &&
                !(moved[one] as String? ?? '').split(' ').any(places.contains))
              '$one: ${places.join(' ')}',
        ].join('\n'),
        isEmpty);
    expect(
        moved.keys.where((one) => notInItsPlace[one]?.isEmpty ?? true), isEmpty,
        reason: 'it is back in its place, or nowhere: take it off the list');
  });

  test('what is said to be gone on purpose is gone, and says why', () {
    expect(
        onPurpose.keys.where((one) => !notInItsPlace.containsKey(one)), isEmpty,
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

  test('another name for the controller loses nothing, another place shows',
      () {
    final Directory lib = Directory.systemTemp.createTempSync('lib');
    addTearDown(() => lib.deleteSync(recursive: true));
    void write(String path, String body) => File('${lib.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(body);
    write('main.dart', 'void main() => run(CartScreen());');
    write('features/cart/screens/a_screen.dart',
        "class CartScreen { build(basket) => Row(basket.removeAll(), Note()); }");
    write('features/order/widgets/note.dart',
        "class Note { build(c) => getTranslated('order_note', c); }");
    write('features/cart/controllers/cart_controller.dart',
        'class CartController { void nobodyAsks() {} }');
    final app = WhatTheAppCanDo.of(lib);
    expect(app.has('cart', 'does', 'removeAll'), isTrue);
    expect(app.has('cart', 'says', 'order_note'), isFalse);
    expect(app.elsewhere('says', 'order_note'), ['order']);
    expect(app.elsewhere('does', 'nobodyAsks'), isEmpty);
  });
}
