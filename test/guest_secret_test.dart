import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/enums/data_source_enum.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/reposotories/data_sync_repo.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/brand/domain/repositories/brand_repository.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/repositories/cart_repository.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service.dart';
import 'package:syriapharmacy/features/category/domain/repositories/category_repo.dart';
import 'package:syriapharmacy/features/notification/domain/repositories/notification_repository.dart';
import 'package:syriapharmacy/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:syriapharmacy/features/search_product/domain/repositories/search_product_repository.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/utill/app_constants.dart';

/// A request as it left the app. One that is asked again is the same object with another guest in it, so what it said is copied. The
/// names in it are the server's as well, so here they are written out.
class _Asked {
  _Asked(RequestOptions options)
      : uri = options.uri,
        body = options.data,
        secret = options.headers['X-Guest-Secret']?.toString();

  final Uri uri;
  final Object? body;
  final String? secret;

  String? get guest => <String, dynamic>{
        ...uri.queryParameters,
        if (body is Map) ...Map<String, dynamic>.from(body! as Map),
      }['guest_id']
          ?.toString();
}

/// The shop, as far as its guests go. It makes one when it is asked to, with a secret for an app that says it can keep one, and while it
/// asks every guest for proof it turns away whoever names a guest without that guest's secret.
class _Shop implements HttpClientAdapter {
  bool knowsOfSecrets = true;
  bool asksEveryGuest = false;
  final Set<String> unreachable = <String>{};

  /// Guests this shop was asked about and does not have: it was restored from a copy older than they are.
  final Set<String> lost = <String>{};
  bool turnsEverybodyAway = false;

  /// What waits here before it is answered, by its path. The shop says when the request has arrived.
  final Map<String, ({Completer<void> arrived, Completer<void> answer})>
      heldBack =
      <String, ({Completer<void> arrived, Completer<void> answer})>{};

  /// What fails here once the guest has been let in, by its path, and what the shop says of it.
  final Map<String, String> failing = <String, String>{};

  int guestsMade = 0;
  final Map<String, String> secrets = <String, String>{};
  final List<_Asked> asked = <_Asked>[];

  /// Made up here, for a secret written into a test is a secret in the repository.
  static String _newSecret() => List<String>.generate(
      64, (_) => Random.secure().nextInt(16).toRadixString(16)).join();

  Iterable<_Asked> askedAt(String path) =>
      asked.where((_Asked request) => request.uri.path == path);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final _Asked request = _Asked(options);
    asked.add(request);

    if (unreachable.contains(request.uri.path)) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'no network');
    }
    if (request.uri.path == '/api/v1/get-guest-id') {
      return _json(_makeAGuest(request.uri));
    }
    heldBack[request.uri.path]?.arrived.complete();
    await heldBack[request.uri.path]?.answer.future;
    if (_turnsAway(request)) {
      return _json(<String, Object>{'message': 'Unauthorized'}, status: 401);
    }
    if (failing.containsKey(request.uri.path)) {
      return _json(<String, Object?>{'message': failing[request.uri.path]},
          status: 401);
    }

    return _json(<String, Object?>{'answered': request.guest});
  }

  bool _turnsAway(_Asked request) =>
      turnsEverybodyAway ||
      lost.contains(request.guest) ||
      asksEveryGuest &&
          (request.secret == null || secrets[request.guest] != request.secret);

  Map<String, Object> _makeAGuest(Uri asked) {
    final String guest = '${56 + ++guestsMade}';
    final bool givesASecret =
        knowsOfSecrets && asked.queryParameters['keeps_a_secret'] == '1';

    return <String, Object>{
      'guest_id': int.parse(guest),
      if (givesASecret) 'guest_secret': secrets[guest] = _newSecret(),
    };
  }

  static ResponseBody _json(Object body, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

/// d:360, the app's half. A guest's order, cart and addresses are asked for by the guest's id, and an id is no proof of anything: it is
/// written on every request. The shop can now give a guest a secret beside the id. The app asks for one, keeps the two together, sends the
/// secret back in one header, and forgets it with the guest.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Shop shop;
  late SharedPreferences preferences;
  late DioClient client;
  late AuthRepository repository;
  late AppDatabase database;

  Future<void> open(Map<String, Object> stored) async {
    DioClient.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.analyticsClientId: 'test-client-id',
      AppConstants.languageCode: 'en',
      ...stored,
    });
    preferences = await SharedPreferences.getInstance();
    client = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = shop,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
      becomeAGuest: () => repository.getGuestId(),
    );
    repository =
        AuthRepository(dioClient: client, sharedPreferences: preferences);
  }

  DataSyncRepo dataSync() => DataSyncRepo(
        dioClient: client,
        sharedPreferences: preferences,
        localDatabase: database,
      );

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    database = AppDatabase.forTesting(NativeDatabase.memory());
    shop = _Shop();
    await open(<String, Object>{});
  });

  tearDown(() => database.close());

  Matcher isRefusedWith(int status) => throwsA(isA<DioException>().having(
      (DioException refusal) => refusal.response?.statusCode,
      'status',
      status));

  void expectNoTraceOfAGuest() {
    expect(preferences.containsKey(AppConstants.guestId), isFalse);
    expect(preferences.containsKey(AppConstants.guestCartId), isFalse);
    expect(preferences.containsKey(AppConstants.guestSecret), isFalse);
    expect(client.dio!.options.headers,
        isNot(contains(AppConstants.guestSecretHeader)));
  }

  group('the shop makes a guest of the installation', () {
    test('and gives it a secret, which is kept beside the id and sent back',
        () async {
      await repository.getGuestId();

      expect(shop.asked.single.uri.toString(),
          'https://shop.test/api/v1/get-guest-id?keeps_a_secret=1');
      expect(preferences.getString(AppConstants.guestId), '57');
      expect(preferences.getString(AppConstants.guestCartId), '57');
      expect(
          preferences.getString(AppConstants.guestSecret), shop.secrets['57']);

      await client.get('/api/v1/cart?guest_id=57');
      expect(shop.asked.last.secret, shop.secrets['57']);

      await open(<String, Object>{
        for (final String key in preferences.getKeys())
          key: preferences.get(key)!,
      });
      await client.get('/api/v1/cart?guest_id=57');
      expect(shop.asked.last.secret, shop.secrets['57'],
          reason: 'the secret has to outlive the run it was given in');
    });

    test('and one that knows of no secrets leaves the app as it always was',
        () async {
      final Map<String, dynamic> headers =
          Map<String, dynamic>.of(client.dio!.options.headers);

      await repository.getGuestId();
      shop.knowsOfSecrets = false;
      await repository.getGuestId();

      expect(preferences.getString(AppConstants.guestId), '58');
      expect(preferences.getString(AppConstants.guestCartId), '58');
      expect(preferences.containsKey(AppConstants.guestSecret), isFalse,
          reason: 'the last guest\'s secret says nothing about this one');
      expect(client.dio!.options.headers, headers);

      await client.get('/api/v1/cart?guest_id=58');
      expect(shop.asked.last.guest, '58');
      expect(shop.asked.last.secret, isNull);
    });

    test('once, however many ask while it is answering', () async {
      await Future.wait(<Future<dynamic>>[
        repository.getGuestId(),
        repository.getGuestId(),
      ]);
      expect(shop.guestsMade, 1);

      await repository.getGuestId();
      expect(shop.guestsMade, 2);
    });

    test('and its answer comes from no cache and goes into none', () async {
      await repository.getGuestId();
      await repository.getGuestId();

      expect(shop.askedAt('/api/v1/get-guest-id'), hasLength(2));
      expect(
          preferences.getKeys().where((String key) =>
              '${preferences.get(key)}'.contains(shop.secrets['58']!)),
          <String>[AppConstants.guestSecret]);
      expect(await database.getAllCacheResponses(), isEmpty);
    });
  });

  group('the secret', () {
    test('is in nothing the client prints', () async {
      final List<String> printed = <String>[];

      await Zone.current.fork(specification: ZoneSpecification(
        print: (Zone self, ZoneDelegate parent, Zone zone, String line) {
          printed.add(line);
        },
      )).run(() async {
        await repository.getGuestId();
        await client.get('/api/v1/cart?guest_id=57');
        shop.unreachable.add('/api/v1/cart');
        await expectLater(client.get('/api/v1/cart?guest_id=57'),
            throwsA(isA<DioException>()));
      });

      expect(printed.join('\n'), contains('/api/v1/get-guest-id'),
          reason: 'the client printed nothing, so this would pass on nothing');
      expect(printed.where((String line) => line.contains(shop.secrets['57']!)),
          isEmpty);
    });

    test('is not filed with an answer it was asked for with', () async {
      await repository.getGuestId();
      await dataSync().fetchData<Response>(
          '/api/v1/products/just-for-you?guest_id=1', DataSourceEnum.client);

      expect(shop.asked.last.secret, shop.secrets['57']);

      final CacheResponseData row =
          (await database.getAllCacheResponses()).single;
      expect(row.header, contains('X-App-Version'));
      expect(row.header, isNot(contains(shop.secrets['57']!)));
      expect(row.header, isNot(contains(AppConstants.guestSecretHeader)));
    });
  });

  group('guest 1, whom the app names where it did not ask who it is,', () {
    test('is this installation\'s own guest in every request that leaves',
        () async {
      await repository.getGuestId();

      final Map<String, Future<dynamic> Function()> requests =
          <String, Future<dynamic> Function()>{
        'the categories': () => CategoryRepository(
                dioClient: client, dataSyncRepoInterface: dataSync())
            .getCategoryList<Response>(source: DataSourceEnum.client),
        'a shop\'s categories': () => CategoryRepository(
                dioClient: client, dataSyncRepoInterface: dataSync())
            .getSellerWiseCategoryList('a-shop'),
        'the brands': () => BrandRepository(
                dioClient: client, dataSyncRepoInterface: dataSync())
            .getBrandList<Response>(source: DataSourceEnum.client),
        'a shop\'s brands': () => BrandRepository(
                dioClient: client, dataSyncRepoInterface: dataSync())
            .getSellerWiseBrandList('a-shop'),
        'the notifications': () =>
            NotificationRepository(dioClient: client).getList(offset: 1),
        'a notification that was read': () =>
            NotificationRepository(dioClient: client).seenNotification(1),
        'a search': () => SearchProductRepository(
                dioClient: client, sharedPreferences: preferences)
            .getSearchProductList(
                'q', null, null, null, null, null, null, null, 1, null),
        'the code of a digital file': () =>
            OrderDetailsRepository(dioClient: client)
                .otpVerificationForDigitalProduct(1, '1234'),
        'an address the theme sent': () =>
            client.get('/api/v1/products/latest?limit=4&guest_id=1'),
        'a question put as a map': () => client.get('/api/v1/products/latest',
            queryParameters: <String, dynamic>{'guest_id': 1}),
      };

      for (final MapEntry<String, Future<dynamic> Function()> request
          in requests.entries) {
        await request.value();

        expect(shop.asked.last.guest, '57', reason: request.key);
        expect(shop.asked.last.secret, shop.secrets['57'], reason: request.key);
      }
    });

    test('is not changed under the caller\'s hands', () async {
      await repository.getGuestId();
      final Map<String, dynamic> question = <String, dynamic>{'guest_id': '1'};
      final Map<String, dynamic> body = <String, dynamic>{'guest_id': '1'};

      await client.post('/api/v1/products/filter',
          queryParameters: question, data: body);

      expect(shop.asked.last.uri.queryParameters['guest_id'], '57');
      expect(shop.asked.last.body, <String, dynamic>{'guest_id': '57'});
      expect(question, <String, dynamic>{'guest_id': '1'});
      expect(body, <String, dynamic>{'guest_id': '1'});
    });

    test(
        'goes out as it is written before there is a guest, and for a customer',
        () async {
      await client.get('/api/v1/products/top-rated?guest_id=1');
      expect(shop.asked.last.guest, '1');
      expect(shop.asked.last.secret, isNull);

      await repository.getGuestId();
      await repository.saveUserToken('token');
      await client.get('/api/v1/products/top-rated?guest_id=1');
      expect(shop.asked.last.guest, '1');
      expect(shop.askedAt('/api/v1/products/top-rated'), hasLength(2));
    });

    test(
        'is still the guest an answer is filed for: one catalogue, not one each',
        () async {
      await repository.getGuestId();
      await client.get(AppConstants.brandUri);
      await repository.getGuestId();
      DioClient.clearMemoryCache();
      final Response<dynamic> answer = await client.get(AppConstants.brandUri);

      expect(shop.askedAt('/api/v1/brands'), hasLength(1));
      expect(answer.data, <String, dynamic>{'answered': '57'});
      expect(
          preferences
              .getKeys()
              .where((String key) => key.startsWith('api_cache_'))
              .every((String key) => key.contains('guest_id=1')),
          isTrue);
    });

    test('leaves the app by one other way, a page the browser opens', () {
      final List<String> addresses = <String>[
        for (final FileSystemEntity entity
            in Directory('lib').listSync(recursive: true))
          if (entity is File && entity.path.endsWith('.dart'))
            for (final String line in entity.readAsLinesSync())
              if (line.contains('AppConstants.baseUrl}') &&
                  line.contains('guest_id=1'))
                entity.path.replaceAll(r'\', '/'),
      ];

      expect(
          addresses,
          <String>[
            'lib/features/order_details/controllers/order_details_controller.dart'
          ],
          reason:
              'an address that is not asked for through DioClient keeps guest 1 and carries no secret');
    });
  });

  group('a shop that asks every guest for proof', () {
    setUp(() => shop.asksEveryGuest = true);

    test('answers what was asked before the installation was a guest',
        () async {
      final List<Response<dynamic>> answers =
          await Future.wait(<Future<Response<dynamic>>>[
        client.get('/api/v1/products/latest?guest_id=1'),
        client.get('/api/v1/products/top-rated?guest_id=1'),
        client.put(AppConstants.tokenUri,
            data: <String, dynamic>{'guest_id': '1', 'cm_firebase_token': 't'}),
      ]);

      expect(shop.guestsMade, 1);
      expect(preferences.getString(AppConstants.guestId), '57',
          reason: 'a refusal that reached the app would have cleared it');
      for (final Response<dynamic> answer in answers) {
        expect(answer.data, <String, dynamic>{'answered': '57'});
      }
      expect(shop.askedAt(AppConstants.tokenUri).last.body,
          <String, dynamic>{'guest_id': '57', 'cm_firebase_token': 't'});
    });

    test('answers a guest an earlier release was given without a secret',
        () async {
      await open(<String, Object>{
        AppConstants.guestId: '12',
        AppConstants.guestCartId: '12',
      });

      final Response<dynamic> answer =
          await client.get('/api/v1/cart?coupon_code=null&guest_id=12');

      expect(answer.data, <String, dynamic>{'answered': '57'});
      expect(preferences.getString(AppConstants.guestId), '57');
      expect(preferences.getString(AppConstants.guestCartId), '57');
      expect(shop.asked.last.uri.queryParameters['coupon_code'], 'null');
    });

    test('answers a guest whose secret it does not take as the next one',
        () async {
      await repository.getGuestId();
      shop.secrets['57'] = 'another one';

      final Response<dynamic> answer =
          await client.get('/api/v1/cart?guest_id=57');

      expect(answer.data, <String, dynamic>{'answered': '58'});
      expect(shop.askedAt('/api/v1/cart'), hasLength(2));
      expect(shop.guestsMade, 2);
    });

    test('is believed when it turns away a customer, or nobody in particular',
        () async {
      await expectLater(
          client.get('/api/v1/customer/info'), isRefusedWith(401));
      await repository.saveUserToken('token');
      await expectLater(
          client.get('/api/v1/cart?guest_id=1'), isRefusedWith(401));

      expect(shop.asked, hasLength(2));
      expect(shop.guestsMade, 0);
    });

    test('has its refusal handed on when it can make no guest', () async {
      shop.unreachable.add('/api/v1/get-guest-id');
      await expectLater(
          client.get('/api/v1/cart?guest_id=1'), isRefusedWith(401));

      shop.unreachable.clear();
      shop.knowsOfSecrets = false;
      await expectLater(
          client.get('/api/v1/cart?guest_id=1'), isRefusedWith(401));

      expect(shop.askedAt('/api/v1/cart'), hasLength(2));
    });
  });

  group('a guest the shop no longer has', () {
    setUp(() async {
      await repository.getGuestId();
      shop.lost.add('57');
    });

    void expectToBeGuest58() {
      expect(preferences.getString(AppConstants.guestId), '58');
      expect(preferences.getString(AppConstants.guestCartId), '58');
      expect(
          preferences.getString(AppConstants.guestSecret), shop.secrets['58']);
      expect(shop.guestsMade, 2);
    }

    test('is followed by another, who is answered at once and from then on',
        () async {
      final List<Response<dynamic>> answers =
          await Future.wait(<Future<Response<dynamic>>>[
        client.get('/api/v1/cart?guest_id=57'),
        client.get('/api/v1/customer/address/list?guest_id=57'),
        client.get('/api/v1/products/top-rated?guest_id=1'),
      ]);
      expectToBeGuest58();
      await client.get('/api/v1/products/most-searching?guest_id=1');

      for (final Response<dynamic> answer in answers) {
        expect(answer.data, <String, dynamic>{'answered': '58'});
      }
      expect(shop.asked.last.guest, '58');
      expect(shop.asked.last.secret, shop.secrets['58']);
      expectToBeGuest58();
    });

    test('is followed by another as soon as the shop can make one', () async {
      shop.unreachable.add('/api/v1/get-guest-id');
      await expectLater(
          client.get('/api/v1/cart?guest_id=57'), isRefusedWith(401));
      await repository.clearSharedData();

      shop.unreachable.clear();
      final Response<dynamic> answer =
          await client.get('/api/v1/products/top-rated?guest_id=1');

      expect(answer.data, <String, dynamic>{'answered': '58'});
      expectToBeGuest58();
    });

    test('is followed by one other, not by one for every refusal', () async {
      shop.turnsEverybodyAway = true;

      for (int time = 1; time <= 3; time++) {
        await expectLater(client.get('/api/v1/products/top-rated?guest_id=1'),
            isRefusedWith(401));
      }

      expect(shop.askedAt('/api/v1/products/top-rated'), hasLength(4),
          reason: 'only the first refusal is worth asking again after');
      expectToBeGuest58();
    });

    test('costs the next one nothing when a request still names it', () async {
      await repository.getGuestId();

      final Response<dynamic> answer =
          await client.get('/api/v1/cart?guest_id=57');

      expect(answer.data, <String, dynamic>{'answered': '58'});
      expectToBeGuest58();
    });
  });

  test('what failed is an answer, and costs a guest nothing', () async {
    await repository.getGuestId();
    shop.failing[AppConstants.duePaymentByDigitalPayment] = 'Payment failed';

    await expectLater(
        client.post(AppConstants.duePaymentByDigitalPayment,
            data: <String, dynamic>{'order_id': 1, 'guest_id': '57'}),
        isRefusedWith(401));

    expect(shop.askedAt(AppConstants.duePaymentByDigitalPayment), hasLength(1));
    expect(shop.guestsMade, 1);
    expect(preferences.getString(AppConstants.guestSecret), shop.secrets['57']);
  });

  test('what failed is an answer, and costs a guest without a secret nothing',
      () async {
    await open(<String, Object>{
      AppConstants.guestId: '12',
      AppConstants.guestCartId: '12',
    });
    shop.failing[AppConstants.duePaymentByDigitalPayment] = 'Payment failed';

    await expectLater(
        client.post(AppConstants.duePaymentByDigitalPayment,
            data: <String, dynamic>{'order_id': 1, 'guest_id': '12'}),
        isRefusedWith(401));

    expect(shop.asked, hasLength(1));
    expect(preferences.getString(AppConstants.guestId), '12');
    expect(preferences.getString(AppConstants.guestCartId), '12');
  });

  group('the guest is forgotten with its secret', () {
    Future<CartController> cartOf(WidgetTester tester) async {
      await tester.pumpWidget(ChangeNotifierProvider<AuthController>(
        create: (_) => AuthController(
            authServiceInterface: AuthService(authRepoInterface: repository)),
        child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold()),
      ));

      return CartController(
          cartServiceInterface: CartService(
              cartRepositoryInterface: CartRepository(
                  dioClient: client, dataSyncRepoInterface: dataSync())));
    }

    testWidgets('once its cart has joined the account that signed in',
        (WidgetTester tester) async {
      final CartController cart = await cartOf(tester);
      await tester.runAsync(() async {
        await repository.getGuestId();
        await repository.clearGuestId();
        await repository.saveUserToken('token');

        shop.unreachable.add(AppConstants.mergeGuestCart);
        await cart.mergeGuestCart();
        expect(
            preferences.getString(AppConstants.guestSecret), shop.secrets['57'],
            reason: 'the cart has not moved yet');

        shop.unreachable.clear();
        await cart.mergeGuestCart();
      });

      for (final _Asked merge in shop.askedAt(AppConstants.mergeGuestCart)) {
        expect(merge.body, <String, dynamic>{'cart_guest_id': '57'});
        expect(merge.secret, shop.secrets['57']);
      }
      expect(shop.askedAt(AppConstants.mergeGuestCart), hasLength(2));
      expectNoTraceOfAGuest();
    });

    testWidgets('and a cart that joined late takes no other guest with it',
        (WidgetTester tester) async {
      final CartController cart = await cartOf(tester);
      await tester.runAsync(() async {
        await repository.getGuestId();
        await repository.clearGuestId();
        await repository.saveUserToken('token');
        final ({Completer<void> arrived, Completer<void> answer}) held = (
          arrived: Completer<void>(),
          answer: Completer<void>(),
        );
        shop.heldBack[AppConstants.mergeGuestCart] = held;
        final Future<void> merging = cart.mergeGuestCart();
        await held.arrived.future;

        await repository.clearSharedData();
        await repository.getGuestId();
        held.answer.complete();
        await merging;
        expect(preferences.getString(AppConstants.guestCartId), '58');

        shop.heldBack.clear();
        await repository.clearGuestId();
        await repository.saveUserToken('token');
        await cart.mergeGuestCart();
      });

      expect(shop.asked.last.body, <String, dynamic>{'cart_guest_id': '58'});
      expect(shop.asked.last.secret, shop.secrets['58']);
      expectNoTraceOfAGuest();
    });

    testWidgets('and not before its id is, when a sign-in keeps that',
        (WidgetTester tester) async {
      final CartController cart = await cartOf(tester);
      await tester.runAsync(() async {
        await repository.getGuestId();
        await repository.saveUserToken('token');
        await cart.mergeGuestCart();
      });

      expect(preferences.getString(AppConstants.guestId), '57');
      expect(client.uploadHeaders[AppConstants.guestSecretHeader],
          shop.secrets['57']);

      await tester.runAsync(repository.clearSharedData);
      expectNoTraceOfAGuest();
    });

    test('and not while a sign-in waits for its code', () async {
      await repository.getGuestId();
      await repository.clearGuestId();

      await client.get('/api/v1/cart?guest_id=${repository.getGuestIdToken()}');

      expect(shop.asked.last.guest, '57');
      expect(shop.asked.last.secret, shop.secrets['57']);
    });
  });

  test('the app itself hands its client the way to become a guest', () {
    expect(
        File('lib/di_container.dart').readAsStringSync(),
        contains(
            'becomeAGuest: () => sl<AuthServiceInterface>().getGuestId()'));
  });
}
