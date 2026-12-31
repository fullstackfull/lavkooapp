import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// I2-10.5: the list is refreshed at start and on storefront change, and the last answer survives a cold start offline.
///
/// `storefront_repository_test` and `storefront_service_test` already drive this chain over the real Dio client -- but over a body
/// THIS REPOSITORY wrote, which is the objection the criterion carried: a key the server renames leaves those tests green, because
/// the body they feed is the app's own idea of the server's answer. That body is also a subset of the real one: it names
/// `country`, `path`, `currency`, `is_default` and `sellable` and not the `state`, `direction`, `languages` or `default_language`
/// the server in fact answers.
///
/// So the body here is GENERATED FROM THE SERVER'S OWN RECORDING of this answer --
/// `test/fixtures/customer_v1_shapes/storefronts.json`, rendered by `tests/Feature/CustomerApi/AnswerShapesTest` in
/// `fullstackfull/lavkoo` against a real database and a real engine and carried across by `tool/sync_customer_v1_shapes.sh`. The
/// recording holds the key paths and the type at each and not one value, so [_answers] supplies the values -- and it is checked
/// TOTAL IN BOTH DIRECTIONS against the recording: a key the server renames, adds or drops makes the first test red and NAMES the
/// path, before any of the behaviour below has run over the wrong body.
///
/// Which half catches what. A rename the app has a fallback for cannot be caught HERE at all: `tryParse` answers a market whose
/// `currency` it cannot read with the one this build knows, which is the same currency the body names, so the two readings come out
/// identical. That is `customer_v1_answer_shapes_test`'s job -- `storefront_country.dart` is bound into it, so every key it reads
/// must be a key this answer carries -- and it was measured, by renaming `entry['currency']`: the binding went red and named
/// `money`, and the nine cases here stayed green. What these cases catch is the CHAIN: a value that is read and then not saved, not
/// read back, or not asked for again. `sellable` is the one field whose answer is deliberately the opposite of what this build
/// believes, so that the chain's own reading of it is visible here too.
///
/// What that buys, and what it does not. The keys and their types are the server's; the values are this file's, because a shape
/// carries none. A behaviour of the server that depends on a value -- what it answers for a market it has paused, say -- is still
/// not reachable from here, and the recorded world has no paused market to record (`StorefrontListing::lifecycleOf` answers `state`
/// alone unless the state is `paused`). Nothing here reaches a backend either: a recording nobody has synced is a recording this
/// suite cannot tell is stale, which `customer_v1_answer_shapes_test` says in full.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, dynamic> recorded = jsonDecode(
      File('test/fixtures/customer_v1_shapes/storefronts.json')
          .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> recordedShape =
      recorded['shape'] as Map<String, dynamic>;

  group('the body the server shapes', () {
    test('has a value here for every key it answers, and for no other key', () {
      final List<String> answered = _pathsOf(recordedShape)..sort();
      final List<String> valued = _answers.keys.toList()..sort();

      expect(valued, answered,
          reason:
              'GET /api/v1/storefronts has changed shape. Read the new answer, decide what the app does with the key, then give it '
              'a value in _answers in the same commit -- do not delete the path to get back to green.');
    });

    test('is the whole answer, and the entries differ from one another', () {
      final Map<String, Object?> body = _bodyFromTheRecording(recordedShape);
      final List<Object?> entries = body['storefronts']! as List<Object?>;

      expect(body.keys.toList()..sort(),
          <String>['default_country', 'enabled', 'storefronts']);
      expect(entries, hasLength(2));
      for (final Object? entry in entries) {
        expect((entry! as Map<String, Object?>).keys.toList()..sort(), <String>[
          'country',
          'currency',
          'default_language',
          'direction',
          'is_default',
          'languages',
          'path',
          'sellable',
          'state',
        ]);
      }
      expect((entries.first! as Map<String, Object?>)['country'], 'SA');
      expect((entries.last! as Map<String, Object?>)['country'], 'KW');
    });
  });

  group('the refresh, over the real client and the server\'s own answer', () {
    test('reads every field the recorded answer carries', () async {
      final _Chain chain = await _chainAnswering(_theRecordedBody);

      expect(await chain.service.refreshStorefronts(), isTrue);

      final List<StorefrontCountry> stored =
          StoredStorefronts(chain.preferences).read();

      expect(stored.map((StorefrontCountry each) => each.code),
          <String>['SA', 'KW']);
      expect(stored.first.currency, 'SAR');
      expect(stored.last.currency, 'KWD');
      expect(stored.first.path, '/sa');
      expect(stored.last.path, '/kw');
      expect(stored.first.sellable, isFalse,
          reason:
              'the answer says so, and this build believes the opposite of Saudi Arabia');
      expect(stored.last.sellable, isTrue,
          reason:
              'the answer says so, and this build believes the opposite of Kuwait');
      expect(stored.first.isDefault, isTrue,
          reason: 'the answer\'s own default_country names it');
      expect(stored.last.isDefault, isFalse);
      // The recorded world's markets name no list of their own and no default language: `StorefrontListing::languagesOf` falls
      // back to the platform's active locales, and the world the shapes were recorded in has none, which is why the recording
      // holds an empty list and a null. What the app does with a market that DOES name languages is pinned by
      // `storefront_list_parsing_test` and `market_language_on_switch_test`, over values this repository supplies on purpose.
      expect(stored.first.languages, isEmpty);
      expect(stored.first.defaultLanguage, isNull);
      // `state` and `direction` are answered and not read: the contract runs one way -- every key the app reads must be one the
      // server answers (`customer_v1_answer_shapes_test`), and a key the app ignores is the server's business.
      expect(stored.first.stopMode, isNull,
          reason: 'no market of the recorded world is paused');
    });

    test('asks for the public list by the URI the backend serves', () async {
      final _Chain chain = await _chainAnswering(_theRecordedBody);

      await chain.service.refreshStorefronts();

      expect(chain.adapter.requests, hasLength(1));
      expect(chain.adapter.requests.single.method, 'GET');
      expect(chain.adapter.requests.single.uri.toString(),
          'https://shop.test/api/v1/storefronts');
    });

    test('takes the field from the key the server names, not from a default',
        () async {
      // The teeth of the two tests above: rename one key, as a server that moved it would, and the field falls back to what this
      // build knows about Kuwait -- browse-only. If `sellable` ever stops driving `sellable`, the case above stops meaning
      // anything, and this is what notices.
      final _Chain chain = await _chainAnswering((RequestOptions _) async {
        final Map<String, Object?> body = _bodyFromTheRecording(recordedShape);
        for (final Object? entry in body['storefronts']! as List<Object?>) {
          final Map<String, Object?> each = entry! as Map<String, Object?>;
          each['can_sell'] = each.remove('sellable');
        }

        return _json(body);
      });

      expect(await chain.service.refreshStorefronts(), isTrue);

      final List<StorefrontCountry> stored =
          StoredStorefronts(chain.preferences).read();

      expect(stored.map((StorefrontCountry each) => each.sellable),
          <bool>[true, false],
          reason:
              'inverted: Saudi Arabia may sell because this BUILD says so and Kuwait may not for the same reason, which is what a '
              'market reads as when the key the server named is read by nobody');
    });
  });

  group('a cold start with no network', () {
    test('still knows which markets may sell, from the last answer', () async {
      final _Chain online = await _chainAnswering(_theRecordedBody);
      expect(await online.service.refreshStorefronts(), isTrue);

      // The restart: a new client, repository, service, choice and controller over the SAME device store, and a network that
      // refuses every request the way an aeroplane does.
      final _Chain offline = await _chainOver(
          online.preferences,
          (RequestOptions options) async => throw DioException.connectionError(
              requestOptions: options, reason: 'no network'));
      final StorefrontChoice choice =
          StorefrontChoice(offline.preferences, enabled: true);
      final StorefrontController controller = StorefrontController(
        storefrontServiceInterface: offline.service,
        storefrontChoice: choice,
      );

      await controller.refresh();

      expect(offline.adapter.requests, hasLength(1),
          reason: 'the start did ask: the answer is what did not arrive');
      expect(controller.available.map((StorefrontCountry each) => each.code),
          <String>['SA', 'KW'],
          reason: 'the last answer is still the answer');
      expect(controller.canSell(StorefrontCountry.kuwait), isTrue,
          reason:
              'the last answer opened it, and this build believes otherwise');
      expect(controller.canSell(StorefrontCountry.saudiArabia), isFalse,
          reason:
              'the last answer had not opened it, and this build believes otherwise');
      expect(StorefrontCountry.fallbackAmong(controller.available).code, 'SA');
    });

    test('is not wiped by a server that answers something unusable', () async {
      final _Chain online = await _chainAnswering(_theRecordedBody);
      expect(await online.service.refreshStorefronts(), isTrue);

      final _Chain broken = await _chainOver(
          online.preferences,
          (RequestOptions _) async =>
              _json(<String, Object>{'storefronts': <Object>[]}));

      expect(await broken.service.refreshStorefronts(), isFalse);
      expect(
          StoredStorefronts(broken.preferences)
              .read()
              .map((StorefrontCountry each) => each.code),
          <String>['SA', 'KW']);
    });
  });

  // The criterion's first clause. A behaviour test of it would have to build the splash, which loads the shop config, decides the
  // update gate and routes four ways; `splash_sends_an_old_build_to_the_update_screen_test` and `push_topic_inventory_test` both read
  // that file's source for the same reason, so this follows them. It is a STRUCTURAL pin and says no more than that the call is
  // there, behind the flag, on both paths that start the app -- what the call then does is the behaviour above.
  group('both ways to start the app ask', () {
    String sourceOf(String path) => File(path).readAsStringSync();

    test('the splash asks once the shop config has loaded', () {
      final String splash =
          sourceOf('lib/features/splash/screens/splash_screen.dart');

      expect(
          RegExp(r'if \(isSuccess\) \{\s*_refreshStorefronts\(\);')
              .hasMatch(splash),
          isTrue,
          reason:
              'the ask hangs off the config load answering yes: before that there is no storefront to ask about');
      expect(
          RegExp(r'void _refreshStorefronts\(\) \{[\s\S]*?'
                  r'if \(!StorefrontConfig\.enabled \|\| appContext == null\) \{[\s\S]*?'
                  r'Provider\.of<StorefrontSwitcher>\([\s\S]*?\)\s*\.followTheServersList\(\)')
              .hasMatch(splash),
          isTrue,
          reason:
              'the ask is the switcher\'s, behind the build flag and a context: a build with storefronts off asks nothing');
    });

    test('a launch from a link asks too, because it starts at the splash', () {
      final String main = sourceOf('lib/main.dart');
      final String router = sourceOf('lib/helper/route_healper.dart');

      expect(main, contains('LaunchLink.isStarting = true;'),
          reason: 'from the first frame a link waits for the start');
      expect(
          RegExp(
                  r'if \(LaunchLink\.isStarting && link\.path != splashScreen\) \{\s*'
                  r'LaunchLink\.hold\(link\);\s*return splashScreen;')
              .hasMatch(router),
          isTrue,
          reason:
              'a link the phone hands to the router during the start is held and the splash, which asks, comes first');
      expect(main, isNot(contains('.initConfig(')),
          reason:
              'a start that loads the config beside the splash would have to ask for the list itself');
    });
  });

  group('a storefront change', () {
    test('asks the server again, over the real client', () async {
      final _Chain chain = await _chainAnswering(_theRecordedBody);
      final StorefrontController controller = StorefrontController(
        storefrontServiceInterface: chain.service,
        storefrontChoice: StorefrontChoice(chain.preferences, enabled: true),
      );

      await controller.refresh();
      expect(chain.adapter.requests, hasLength(1), reason: 'the start');

      final bool saved = await controller.choose(StorefrontCountry.kuwait);

      expect(saved, isTrue);
      expect(chain.preferences.getString(AppConstants.storefrontCountry), 'KW');
      expect(chain.adapter.requests, hasLength(2),
          reason: 'the choice asked the server about the market it moved to');
      expect(chain.adapter.requests.last.uri.toString(),
          'https://shop.test/api/v1/storefronts');
      expect(controller.current.code, 'KW');
      expect(controller.saleGate.storefrontMaySell, isTrue,
          reason:
              'the server\'s own answer opened Kuwait, which is not what this build would have said about it');
    });

    test('keeps the choice even when the answer about it never arrives',
        () async {
      final _Chain chain = await _chainAnswering(_theRecordedBody);
      final StorefrontController controller = StorefrontController(
        storefrontServiceInterface: chain.service,
        storefrontChoice: StorefrontChoice(chain.preferences, enabled: true),
      );
      await controller.refresh();

      chain.adapter.answer = (RequestOptions options) async =>
          throw DioException.connectionError(
              requestOptions: options, reason: 'no network');

      expect(await controller.choose(StorefrontCountry.kuwait), isTrue);
      expect(chain.preferences.getString(AppConstants.storefrontCountry), 'KW');
      expect(
          StoredStorefronts(chain.preferences)
              .read()
              .map((StorefrontCountry each) => each.code),
          <String>['SA', 'KW'],
          reason: 'the previous answer is not thrown away by a failed ask');
    });
  });
}

/// The value this file supplies for one key path of the recording, and why that value.
///
/// There is one of these for every key the server answers, and the set is checked against the recording in both directions, so this
/// map is the place a change to the answer has to be read and decided. [perEntry] gives one value per generated storefront, so the
/// list can carry a default market and a market that is not the default.
class _Answered {
  const _Answered(this.perEntry, {required this.why});

  final List<Object?> perEntry;
  final String why;
}

/// One value per key path of `GET /api/v1/storefronts`, as the recording names those paths.
///
/// Two storefronts: Saudi Arabia, which the answer names its default and marks sellable, and Kuwait, which it lists and has not
/// opened for selling. That pair is the smallest one that tells a default from a listed market and an open market from a
/// browse-only one.
const Map<String, _Answered> _answers = <String, _Answered>{
  'enabled': _Answered(<Object?>[true],
      why: 'storefronts are on, or the answer lists nothing to read'),
  'default_country': _Answered(<Object?>['SA'],
      why: 'the market the answer falls its customers back to'),
  'storefronts.[].country': _Answered(<Object?>['SA', 'KW'],
      why: 'the default market and one it lists beside it'),
  'storefronts.[].path': _Answered(<Object?>['sa', 'kw'],
      why: 'the server sends it without a leading slash, which the app adds'),
  'storefronts.[].currency': _Answered(<Object?>['SAR', 'KWD'],
      why:
          'the money each market sells in; KWD is one of the three-decimal ones'),
  'storefronts.[].is_default': _Answered(<Object?>[true, false],
      why:
          'the entry\'s own flag, which the app reads only from a stored list'),
  // THE OPPOSITE WAY ROUND FROM WHAT THIS BUILD BELIEVES, and that is the point. `tryParse` falls back to the built-in answer for a
  // market whose `sellable` it cannot read -- Saudi Arabia may sell, every other market is browse-only -- so a body that says the
  // same thing cannot tell the server's answer from the build's own opinion: renaming the key the parser reads left the assertions
  // below green when they said `[true, false]`. Both of these are answers the selling gate really gives (`StorefrontSellingGate`
  // refuses a market whose money or legal readiness is not settled, Saudi Arabia included), and read the wrong way they come out
  // inverted.
  'storefronts.[].sellable': _Answered(<Object?>[false, true],
      why:
          'the selling gate\'s answer per market: the default market not open yet, and a market beside it that is'),
  'storefronts.[].state': _Answered(<Object?>['active', 'active'],
      why:
          'StorefrontLifecycle::statusOf. Only `paused` adds stop_mode, stop_message, stop_until and redirect_to, and the recorded '
          'world pauses nothing, so the app\'s reading of those four is pinned by storefront_list_parsing_test instead'),
  // The path ends in `[]` because the recording calls this a list, and the value here is that list's ELEMENTS: the recording holds
  // `{"[]": "empty"}`, a list that was empty when the answer was recorded, so it knows nothing about an element and this supplies
  // none. The day the server answers a market's languages the recording becomes `{"[]": "string"}`, this path stays the path, and
  // the list below is what has to be decided again.
  'storefronts.[].languages.[]': _Answered(<Object?>[<String>[], <String>[]],
      why:
          'StorefrontListing::languagesOf falls back to the platform\'s active locales and the world the shapes were recorded in '
          'has none'),
  'storefronts.[].default_language': _Answered(<Object?>[null, null],
      why:
          'null for the same reason: there is no list for a default to come from'),
  'storefronts.[].direction': _Answered(<Object?>['ltr', 'ltr'],
      why: 'answered beside the languages and read by nobody in this app'),
};

const int _entriesGenerated = 2;

/// The answer body, built from the recording: every key the server named, with the value [_answers] gives it.
Map<String, Object?> _bodyFromTheRecording(Map<String, dynamic> shape) =>
    _valueFromTheRecording(shape, '', 0)! as Map<String, Object?>;

/// One value of the answer, walked the way [_pathsOf] walks it so that the two cannot disagree about what a path is.
///
/// A recorded value is one of three things: a list whose elements the recording shapes (the storefronts), which is generated; a
/// list whose elements it knows nothing about because the recorded one was empty, whose value [_answers] supplies whole at the
/// `[]` path; and anything else, which is a leaf.
Object? _valueFromTheRecording(dynamic type, String path, int index) {
  if (type is! Map) {
    return _valueOf(path, index);
  }

  final dynamic elements = type['[]'];

  if (elements == null) {
    return <String, Object?>{
      for (final dynamic key in type.keys)
        '$key': _valueFromTheRecording(
            type[key], path.isEmpty ? '$key' : '$path.$key', index),
    };
  }

  if (elements is Map) {
    return List<Object?>.generate(_entriesGenerated,
        (int entry) => _valueFromTheRecording(elements, '$path.[]', entry));
  }

  final Object? supplied = _valueOf('$path.[]', index);
  if (supplied is! List) {
    throw StateError(
        '$path is a list in the answer, so _answers must give a list of its elements at $path.[]');
  }

  return supplied;
}

Future<ResponseBody> _theRecordedBody(RequestOptions options) async =>
    _json(_bodyFromTheRecording(jsonDecode(
        File('test/fixtures/customer_v1_shapes/storefronts.json')
            .readAsStringSync())['shape'] as Map<String, dynamic>));

Object? _valueOf(String path, int index) {
  final _Answered? answered = _answers[path];
  if (answered == null) {
    throw StateError(
        'GET /api/v1/storefronts answers $path and nothing here says what the app does with it: give it an entry in _answers');
  }

  return answered.perEntry[index % answered.perEntry.length];
}

/// Every key path the recording names, with `[]` standing for a list, so a difference can be read as a path rather than two trees.
List<String> _pathsOf(dynamic shape, [String prefix = '']) {
  if (shape is! Map) {
    return <String>[prefix];
  }

  final List<String> paths = <String>[];
  shape.forEach((dynamic key, dynamic value) {
    final String name = '$key';
    final String path = prefix.isEmpty
        ? name
        : name == '[]'
            ? '$prefix.[]'
            : '$prefix.$name';
    paths.addAll(value is Map ? _pathsOf(value, path) : <String>[path]);
  });

  return paths;
}

/// Answers every request from a script, which can be replaced mid-test, and remembers what was asked.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.answer);

  Future<ResponseBody> Function(RequestOptions options) answer;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

/// The real chain, from the HTTP client to the device store, over one set of preferences.
class _Chain {
  const _Chain({
    required this.preferences,
    required this.adapter,
    required this.service,
  });

  final SharedPreferences preferences;
  final _ScriptedAdapter adapter;
  final StorefrontService service;
}

ResponseBody _json(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

Future<_Chain> _chainAnswering(
    Future<ResponseBody> Function(RequestOptions options) answer) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppConstants.analyticsClientId: 'test-client-id',
    AppConstants.languageCode: 'en',
  });

  return _chainOver(await SharedPreferences.getInstance(), answer);
}

/// A second chain over preferences that already hold an answer, which is what a restart is.
Future<_Chain> _chainOver(
  SharedPreferences preferences,
  Future<ResponseBody> Function(RequestOptions options) answer,
) async {
  final _ScriptedAdapter adapter = _ScriptedAdapter(answer);

  return _Chain(
    preferences: preferences,
    adapter: adapter,
    service: StorefrontService(
      storefrontRepositoryInterface: StorefrontRepository(
        dioClient: DioClient(
          'https://shop.test',
          Dio()..httpClientAdapter = adapter,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: preferences,
        ),
        sharedPreferences: preferences,
      ),
      enabled: true,
    ),
  );
}
