import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/reads_of_the_shop.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/local/kept_answers.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Fails the first [failures] of every address, and answers after that.
class _BrokenLine implements HttpClientAdapter {
  _BrokenLine({required this.failures, required this.how});

  final int failures;
  final DioExceptionType how;
  final List<RequestOptions> asked = <RequestOptions>[];

  int timesOf(String path) => asked.where((one) => one.path == path).length;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    if (timesOf(options.path) <= failures) {
      throw DioException(requestOptions: options, type: how);
    }

    return ResponseBody.fromString(jsonEncode({'of': options.path}), 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

/// A read whose answer got lost is asked for once more; an order and a payment never are, though they go by the same method.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = await SharedPreferences.getInstance();
  });

  DioClient clientOver(_BrokenLine line, {KeptAnswers? kept}) {
    final client = DioClient('https://shop.test', Dio(),
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: settings,
        kept: kept);
    client.dio!.httpClientAdapter = line;
    DioClient.clearMemoryCache();
    addTearDown(DioClient.clearMemoryCache);

    return client;
  }

  for (final how in <DioExceptionType>[
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  ]) {
    test('a page is asked for once more after ${how.name}, and waited for less',
        () async {
      final line = _BrokenLine(failures: 1, how: how);
      final answer =
          await clientOver(line).get('/api/v1/customer/order/list?limit=10');

      expect(answer.statusCode, 200);
      expect(line.asked.length, 2);
      expect(line.asked.last.receiveTimeout,
          lessThan(const Duration(seconds: 30)));
      expect(line.asked.last.connectTimeout,
          lessThan(const Duration(seconds: 30)));
    });
  }

  test('it is asked for once more and not for ever', () async {
    final line =
        _BrokenLine(failures: 9, how: DioExceptionType.connectionError);
    await expectLater(clientOver(line).get('/api/v1/customer/order/list'),
        throwsA(isA<DioException>()));
    expect(line.asked.length, 2);
  });

  test('what the shop did answer, however badly, is not asked again', () async {
    final line = _BrokenLine(failures: 1, how: DioExceptionType.badResponse);
    await expectLater(clientOver(line).get('/api/v1/customer/order/list'),
        throwsA(isA<DioException>()));
    expect(line.asked.length, 1);
  });

  for (final uri in <String>[
    '${AppConstants.orderPlaceUri}?address_id=1&payment=cash',
    '${AppConstants.walletPayment}?address_id=1',
    '/api/v1/customer/order/deliveryman-reviews',
    '/api/v1/customer/order/place/',
    '/api/v1/coupon/apply?code=A',
    '/api/v1/auth/logout',
    '/api/v1/an-address-nobody-looked-at',
  ]) {
    test('$uri is asked once, and waited for as long as ever', () async {
      final line =
          _BrokenLine(failures: 1, how: DioExceptionType.receiveTimeout);
      await expectLater(
          clientOver(line).get(uri), throwsA(isA<DioException>()));
      expect(line.asked.length, 1);
      expect(line.asked.single.receiveTimeout, const Duration(seconds: 60));
      expect(ReadsOfTheShop.include(uri), isFalse);
    });
  }

  test('what is posted is sent once', () async {
    final line = _BrokenLine(failures: 1, how: DioExceptionType.receiveTimeout);
    await expectLater(clientOver(line).post('/api/v1/cart/add', data: {}),
        throwsA(isA<DioException>()));
    expect(line.asked.length, 1);
  });

  group('kept in the database', () {
    late AppDatabase database;
    late KeptInTheDatabase kept;
    final now = DateTime(2026, 1, 20, 12);

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      kept = KeptInTheDatabase(database);
    });
    tearDown(() => database.close());

    test('an answer is there without a connection, and not among the settings',
        () async {
      const uri = '/api/v1/brands?limit=10';
      final line =
          _BrokenLine(failures: 0, how: DioExceptionType.connectionError);
      await clientOver(line, kept: kept).get(uri);
      await pumpEventQueue();
      expect(settings.getKeys().where((key) => key.startsWith('api_cache_')),
          isEmpty);

      final dead =
          _BrokenLine(failures: 99, how: DioExceptionType.connectionError);
      final answer = await clientOver(dead, kept: kept).get(uri);
      expect(answer.data['of'], contains('/api/v1/brands'));
      expect(dead.timesOf(uri), 0);
    });

    test('what is too old, too much or too large does not stay', () async {
      await kept.keep('old', 'x',
          since: now.subtract(KeptAnswersLimit.age * 2));
      final large = 'x' * (KeptAnswersLimit.one - 1);
      for (int one = 0; one < 12; one++) {
        await kept.keep('$one', large, since: now.add(Duration(minutes: one)));
      }
      await kept.keep('huge', 'x' * (KeptAnswersLimit.one + 1), since: now);
      await kept.tidy(now: now);

      expect(await kept.of('old'), isNull);
      expect(await kept.of('huge'), isNull);
      expect([
        for (int one = 0; one < 12; one++)
          if (await kept.of('$one') != null) one
      ], [
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        11
      ]);
    });

    test('a storefront is forgotten without the others', () async {
      const keys = ['/a#ar#one', '/a#ar#two', '/a#ar'];
      for (final key in keys) {
        await kept.keep(key, 'x', since: now);
      }
      await kept.forgetStorefront('one');
      expect([for (final key in keys) await kept.of(key) != null],
          [false, true, true]);
      await kept.forgetAll();
      expect(await kept.of('/a#ar'), isNull);
    });

    test(
        'the copies earlier versions left among the settings go, and only those',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'api_cache_/api/v1/brands#en': '[]',
        'api_cache_/api/v1/brands#en_time': 1,
        'theme': true,
      });
      final left = await SharedPreferences.getInstance();
      await KeptAmongTheSettings(left).forgetAll();
      expect(left.getKeys(), {'theme'});
    });
  });
}
