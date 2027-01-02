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
/// 3. **Every key the app reads is one the server answers.** Each bound model's source is read for the keys it takes out
///    of a JSON map, and each must be answered by one of the endpoints that model serves -- or be named in
///    `noRowOfThatKind` with the reason, which is always that the backend's test world has no row of that kind (no
///    delivery man, no order edit, no cart variation, no seen notification, and a shipping-eligibility switch that is
///    off). A key the server renamed leaves the answer and is then in neither place, so this fails. A companion case
///    refuses an excuse the server does in fact answer, so the list cannot quietly outlive its reason.
///
/// What it does not do. Nothing here reaches the backend, so a copy nobody synced is a copy this suite cannot tell is
/// stale; `SOURCE.txt` makes it recognisable and no more, and closing that needs a cross-repository read from CI, which
/// is an owner decision.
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

  group('every key the app reads is one the server answers', () {
    for (final _Binding binding in _bindings) {
      Set<String> answeredBy(_Binding of) {
        final Set<String> answered = <String>{};
        for (final String endpoint in of.endpoints) {
          final Map<String, dynamic> shape = jsonDecode(
                  File('${shapes.path}/$endpoint.json').readAsStringSync())
              as Map<String, dynamic>;
          answered.addAll(_keyNamesOf(shape['shape']));
        }

        return answered;
      }

      test('${binding.screen}: ${binding.model.split('/').last}', () {
        final Set<String> answered = answeredBy(binding);
        final RegExp readsAKey =
            RegExp('(?:${binding.readsFrom.map(RegExp.escape).join('|')})'
                r"""\[['"]([^'"]+)['"]\]""");
        final List<String> read = readsAKey
            .allMatches(File(binding.model).readAsStringSync())
            .map((RegExpMatch match) => match.group(1)!)
            .toSet()
            .toList()
          ..sort();

        expect(read, isNotEmpty,
            reason: '${binding.model} reads no json key: has it moved?');

        final List<String> unanswered = read
            .where((String key) =>
                !answered.contains(key) &&
                !binding.noRowOfThatKind.contains(key))
            .toList();

        expect(unanswered, isEmpty,
            reason:
                '${binding.model} reads ${unanswered.join(', ')}, which no answer of '
                '${binding.endpoints.join(', ')} carries. Either the server renamed it -- fix the app -- or the '
                'backend test world has no row of that kind, in which case add it to noRowOfThatKind with the reason.');
      });

      test(
          '${binding.screen}: nothing is excused that the server does in fact answer',
          () {
        final Set<String> answered = answeredBy(binding);
        final List<String> excusedButAnswered = binding.noRowOfThatKind
            .where((String key) => answered.contains(key))
            .toList();

        expect(excusedButAnswered, isEmpty,
            reason:
                'the backend world now answers ${excusedButAnswered.join(', ')} for '
                '${binding.endpoints.join(', ')}: take them out of noRowOfThatKind so the key is checked rather than '
                'excused');
      });
    }
  });
}

/// A model of this app, the answers it is written against, and the keys those answers have no row to carry.
class _Binding {
  const _Binding({
    required this.screen,
    required this.model,
    required this.endpoints,
    required this.noRowOfThatKindReason,
    required this.noRowOfThatKind,
    this.readsFrom = const <String>['json'],
  });

  final String screen;
  final String model;
  final List<String> endpoints;
  final String noRowOfThatKindReason;
  final List<String> noRowOfThatKind;

  /// The names this model's own code gives the map it takes keys out of. `json` is the convention of every generated model of this
  /// app and so the default; a model written by hand names the map after what it is reading, and its keys are then read out of
  /// those names instead -- a binding that leaves this at the default for such a model finds no key at all, which the first case
  /// below refuses rather than passes.
  final List<String> readsFrom;
}

const List<_Binding> _bindings = <_Binding>[
  _Binding(
    screen: 'the order history and one order',
    model: 'lib/features/order/domain/models/order_model.dart',
    endpoints: <String>[
      'order-list',
      'order-details',
      'order-by-id',
      'order-track'
    ],
    noRowOfThatKindReason:
        'the order of the backend world has no delivery man, no edit and no copy of its shipping address: it is placed '
        'through the API checkout without an address_id, so `shipping_address_data` is an empty list and the nested '
        'address keys have nothing to be carried by. The delivery-service keys are a provider\'s and the verification '
        'keys a verified delivery\'s',
    noRowOfThatKind: <String>[
      'address',
      'address_type',
      'city',
      'contact_person_name',
      'country',
      'country_code',
      'delivery_service_name',
      'delivery_type',
      'deliveryman_assigned_at',
      'deliveryman_charge',
      'edit_due_amount',
      'edit_return_amount',
      'edited_status',
      'email',
      'f_name',
      'image',
      'image_full_url',
      'l_name',
      'latitude',
      'longitude',
      'phone',
      'third_party_delivery_tracking_id',
      'verification_status',
      'zip',
    ],
  ),
  _Binding(
    screen: 'the cart',
    model: 'lib/features/cart/domain/models/cart_model.dart',
    endpoints: <String>['cart'],
    noRowOfThatKindReason:
        'the cart row is of a simple product bought at its own price: no variation, no choice of one, no shop block '
        'and no shipping method chosen yet',
    noRowOfThatKind: <String>[
      'discounted_price',
      'image',
      'max_quantity',
      'seller',
      'shipping_method_id',
      'variation',
      'variation_indexes',
    ],
  ),
  _Binding(
    screen: 'the wallet statement',
    model: 'lib/features/wallet/domain/models/wallet_transaction_model.dart',
    endpoints: <String>['wallet-list'],
    noRowOfThatKindReason: 'nothing is excused: every key is answered',
    noRowOfThatKind: <String>[],
  ),
  _Binding(
    screen: 'the points statement',
    model: 'lib/features/loyaltyPoint/domain/models/loyalty_point_model.dart',
    endpoints: <String>['loyalty-list'],
    noRowOfThatKindReason: 'nothing is excused: every key is answered',
    noRowOfThatKind: <String>[],
  ),
  _Binding(
    screen: 'the notification list',
    model: 'lib/features/notification/domain/models/notification_model.dart',
    endpoints: <String>['notifications'],
    noRowOfThatKindReason:
        'the two keys of a SEEN record, which only a customer who has opened a notification has',
    noRowOfThatKind: <String>['notification_id', 'user_id'],
  ),
  _Binding(
    screen: 'the markets the app may offer',
    model: 'lib/features/storefront/domain/models/storefront_country.dart',
    endpoints: <String>['storefronts'],
    // Not `json`: this model was written by hand, and it names the answer `body` and one of its entries `entry`.
    readsFrom: <String>['entry', 'body'],
    noRowOfThatKindReason:
        'the four keys of a PAUSED market. StorefrontListing::lifecycleOf answers `state` alone unless the state is `paused`, and '
        'then adds stop_mode, stop_message, stop_until and redirect_to; no market of the recorded world is paused, so the four '
        'have nothing to be carried by. What the app does with them is pinned by storefront_list_parsing_test and '
        'storefront_maintenance_screen_test',
    noRowOfThatKind: <String>[
      'redirect_to',
      'stop_message',
      'stop_mode',
      'stop_until',
    ],
  ),
  _Binding(
    screen: 'the address book',
    model: 'lib/features/address/domain/models/address_model.dart',
    endpoints: <String>['address-list'],
    noRowOfThatKindReason:
        'two keys the server adds only while the shipping-eligibility switch is ON, which it is not: '
        '`StorefrontAddressService` asks `ShippingEligibility::isOn()` before adding either. And the place of the directory, '
        'which an address has only where the shop serves its places',
    noRowOfThatKind: <String>[
      'place_id',
      'storefront_can_deliver',
      'storefront_delivery_refusal',
    ],
  ),
];

/// The key NAMES a shape carries, at any depth, without the notations that are not keys.
Set<String> _keyNamesOf(dynamic shape) {
  if (shape is! Map) {
    return <String>{};
  }

  final Set<String> names = <String>{};
  shape.forEach((dynamic key, dynamic value) {
    final String name = '$key';
    if (name != '[]' && name != '(or)') {
      names.add(name.endsWith('?') ? name.substring(0, name.length - 1) : name);
    }
    names.addAll(_keyNamesOf(value));
  });

  return names;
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
