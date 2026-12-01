import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app half of the customer v1 answer contract: a change to an answer this app parses cannot pass unnoticed HERE.
///
/// Every `*_test.dart` beside this one that reads a payload reads a payload a person captured from a running backend and
/// pasted in. Those are worth having -- they pin what each model does with a real answer -- but they can only notice a
/// change to the APP. The server could rename a key tomorrow and every one of them would stay green, because the payload
/// they read is a string in this repository and not something the server said. The seller app has had the other half of
/// this since K-V1.3; the customer app had neither half, which is what this closes.
///
/// So the fixtures under `test/fixtures/customer_v1_shapes` are not written here. They are rendered by
/// `tests/Feature/CustomerApi/AnswerShapesTest` and `ConfigAnswerShapeTest` in `fullstackfull/lavkoo`, against a real
/// database and a real engine, and carried across unchanged by `tool/sync_customer_v1_shapes.sh`. Each holds the SHAPE of
/// one answer: every key path and the type at each, and not one value.
///
/// Two things are checked, and they fail for two different reasons:
///
/// 1. **The copy is the server's.** The manifest lists exactly the files that are here, each file names the endpoint it
///    belongs to, and `SOURCE.txt` names the backend commit it came from. A file edited or added by hand on this side is
///    red.
/// 2. **The contract is the one the app was written against.** `customer_v1_expected_keys.json` is this repository's own
///    record of the key paths each answer carried when the app was last read against it. When the server moves a key, the
///    next sync changes the shape and not this record, so the test is red and NAMES the path. Whoever accepts the change
///    fixes the app's reading of it and refreshes the record in the same commit. That is the step that was missing: there
///    was nowhere for the app to say "this is the answer I was built for".
///
/// What it does not do. Nothing here reaches the backend, so a copy nobody synced is a copy this suite cannot tell is
/// stale; `SOURCE.txt` makes it recognisable and no more, and closing that needs a cross-repository read from CI, which is
/// an owner decision. And it does not yet do what the seller suite's third group does -- read each bound model's source
/// for the keys it takes out of a JSON map and require the server to answer every one. That is the next step here and is
/// named rather than implied.
void main() {
  final Directory shapes = Directory('test/fixtures/customer_v1_shapes');
  final Map<String, dynamic> manifest =
      jsonDecode(File('${shapes.path}/MANIFEST.json').readAsStringSync())
          as Map<String, dynamic>;
  final Map<String, dynamic> expected = jsonDecode(
      File('test/fixtures/customer_v1_expected_keys.json')
          .readAsStringSync()) as Map<String, dynamic>;

  final List<String> recorded = shapes
      .listSync()
      .whereType<File>()
      .map((File file) => file.uri.pathSegments.last)
      .where((String name) => name.endsWith('.json') && name != 'MANIFEST.json')
      .toList()
    ..sort();

  group('the vendored copy of the customer v1 answer shapes', () {
    test('is exactly what the backend manifest lists', () {
      final List<String> listed =
          ((manifest['files'] as Map<String, dynamic>).keys.toList())..sort();

      expect(recorded, listed,
          reason:
              'a shape added or removed by hand here: re-run tool/sync_customer_v1_shapes.sh against a lavkoo checkout');
    });

    test(
        'says which backend commit it came from, so a stale copy can be recognised',
        () {
      final String source =
          File('${shapes.path}/SOURCE.txt').readAsStringSync();
      final RegExpMatch? commit =
          RegExp(r'backend commit: ([0-9a-f]{40})').firstMatch(source);

      expect(commit, isNotNull,
          reason: 'SOURCE.txt must name the backend commit: $source');
      expect(source, contains('copied files:   ${recorded.length}'),
          reason:
              'SOURCE.txt counts a different number of files than are here');
    });

    test('is not empty, and every file names the endpoint it belongs to', () {
      expect(recorded.length, greaterThan(10),
          reason: 'the sync copied almost nothing');

      for (final String name in recorded) {
        final Map<String, dynamic> shape =
            jsonDecode(File('${shapes.path}/$name').readAsStringSync())
                as Map<String, dynamic>;

        expect(
            RegExp(r'^(GET|POST|PUT|DELETE) /api/v1/')
                .hasMatch(shape['endpoint'] as String),
            isTrue,
            reason:
                '$name does not name a customer v1 endpoint: ${shape['endpoint']}');
        expect(shape['shape'], isNotNull, reason: '$name carries no shape');
      }
    });
  });

  group('the contract the app was written against', () {
    test('covers exactly the answers that were synced', () {
      final List<String> named = (expected.keys.toList())..sort();

      expect(
          named,
          recorded
              .map((String name) => name.substring(0, name.length - 5))
              .toList(),
          reason:
              'an answer was added or removed on the server: read it, then refresh '
              'test/fixtures/customer_v1_expected_keys.json in the same commit');
    });

    for (final String file in recorded) {
      final String endpoint = file.substring(0, file.length - 5);

      test('$endpoint answers the key paths the app was read against', () {
        final Map<String, dynamic> shape =
            jsonDecode(File('${shapes.path}/$file').readAsStringSync())
                as Map<String, dynamic>;
        final List<String> now = _pathsOf(shape['shape'])..sort();
        final List<String> then = ((expected[endpoint] as List<dynamic>)
            .cast<String>()
            .toList())
          ..sort();

        expect(now, then,
            reason:
                'the server has moved a key of $endpoint. Say which screen reads it, fix the app\'s reading of it, '
                'and refresh test/fixtures/customer_v1_expected_keys.json in the same commit.');
      });
    }
  });
}

/// Every key path of a shape with the type at its leaf, so a difference can be NAMED rather than printed as two trees.
List<String> _pathsOf(dynamic shape, [String prefix = '']) {
  if (shape is! Map) {
    return <String>[prefix.isEmpty ? shape.toString() : '$prefix: $shape'];
  }

  final List<String> paths = <String>[];
  shape.forEach((dynamic key, dynamic value) {
    paths.addAll(_pathsOf(value, prefix.isEmpty ? '$key' : '$prefix.$key'));
  });

  return paths;
}
