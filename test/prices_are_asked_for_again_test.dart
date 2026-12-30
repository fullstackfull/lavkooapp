import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/page/kept_copy_note.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/dynamic_theme_service_interface.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// Prices, offers, lists and the look of the shop are asked for again by their age and when the app comes back after a while. Without a
/// connection the last copy stays, and says of when it is.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String deals = '/api/v1/flash-deals';
  final DateTime noon = DateTime(2026, 5, 4, 12);
  late DateTime clock;
  late _Shop shop;
  late DioClient client;

  setUp(() async {
    clock = noon;
    HowFresh.now = () => clock;
    HowFresh.shownSince.value = null;
    HowFresh.askAgain();
    DioClient.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.languageCode: 'en',
      AppConstants.analyticsClientId: 'client',
    });
    shop = _Shop();
    client = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = shop,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: await SharedPreferences.getInstance(),
    );
  });
  tearDown(() => HowFresh.now = DateTime.now);

  Future<Object?> price() async =>
      ((await client.get(deals)).data as Map<String, dynamic>)['price'];

  test('a price is kept for five minutes and asked for again after them',
      () async {
    expect(await price(), 1);
    clock = noon.add(const Duration(minutes: 4));
    expect(await price(), 1);
    clock = noon.add(const Duration(minutes: 6));
    expect(await price(), 2);
  });

  test('whether the look of the shop has changed is asked every time',
      () async {
    await client.get(AppConstants.themeVersionUri);
    await client.get(AppConstants.themeVersionUri);
    expect(
        shop.asked.where(
            (String path) => path.contains(AppConstants.themeVersionUri)),
        hasLength(2));
  });

  test('what is pulled down is asked for, young or not', () async {
    expect(await price(), 1);
    clock = noon.add(const Duration(minutes: 1));
    HowFresh.askAgain();
    expect(await price(), 2);
  });

  test('without a connection the last price stays and says of when it is',
      () async {
    expect(await price(), 1);
    expect(HowFresh.shownSince.value, isNull);

    shop.isOutOfReach = true;
    clock = noon.add(const Duration(hours: 3));
    expect(await price(), 1);
    expect(HowFresh.shownSince.value, noon);
    expect(await price(), 1, reason: 'as often as it is asked for');

    shop.isOutOfReach = false;
    expect(await price(), 2);
    expect(HowFresh.shownSince.value, isNull);
  });

  test('what the shop refuses is refused, and what was never there fails',
      () async {
    shop.isOutOfReach = true;
    await expectLater(client.get(deals), throwsA(isA<DioException>()));

    shop.isOutOfReach = false;
    await price();
    shop.refuses = true;
    clock = noon.add(const Duration(hours: 3));
    await expectLater(client.get(deals), throwsA(isA<DioException>()));
    expect(HowFresh.shownSince.value, isNull);
  });

  group('the app comes back', () {
    int told = 0;
    void tell() => told++;
    setUp(() {
      told = 0;
      HowFresh.isBack.addListener(tell);
      addTearDown(() => HowFresh.isBack.removeListener(tell));
    });

    void away(Duration time) {
      HowFresh.follow(AppLifecycleState.inactive);
      HowFresh.follow(AppLifecycleState.hidden);
      HowFresh.follow(AppLifecycleState.paused);
      clock = clock.add(time);
      HowFresh.follow(AppLifecycleState.hidden);
      HowFresh.follow(AppLifecycleState.inactive);
      HowFresh.follow(AppLifecycleState.resumed);
    }

    test('after a while: whoever shows prices is told, and once', () {
      away(const Duration(minutes: 20));
      expect(told, 1);
    });

    test('after a moment, or from under a sheet of the system: nobody is', () {
      away(const Duration(seconds: 40));
      HowFresh.follow(AppLifecycleState.inactive);
      HowFresh.follow(AppLifecycleState.resumed);
      expect(told, 0);
    });

    test('a list on screen gets its new prices, as far as it was read',
        () async {
      int price = 10;
      bool answers = true;
      final List<int> asked = <int>[];
      final NarrowedProducts list = NarrowedProducts(
          (String words, Narrowing narrowing, int offset) async {
        asked.add(offset);
        if (!answers) return null;
        return ProductModel(offset: offset, totalSize: 40, products: <Product>[
          Product(id: offset, unitPrice: price.toDouble()),
        ]);
      });
      addTearDown(list.dispose);
      List<double?> prices() =>
          list.products.map((Product product) => product.unitPrice).toList();

      await list.askFor();
      await list.goOn(2);
      asked.clear();
      price = 8;

      away(const Duration(minutes: 20));
      expect(prices(), <double>[10, 10], reason: 'it stays until they come');
      await pumpEventQueue();
      expect(prices(), <double>[8, 8]);
      expect(asked, <int>[1, 2]);

      answers = false;
      away(const Duration(minutes: 20));
      await pumpEventQueue();
      expect(prices(), <double>[8, 8], reason: 'the shop did not answer');
    });
  });

  testWidgets('the app itself notes when it leaves and comes back',
      (WidgetTester tester) async {
    int told = 0;
    void tell() => told++;
    HowFresh.isBack.addListener(tell);
    addTearDown(() => HowFresh.isBack.removeListener(tell));
    await TheAppAsItStarts.on(tester, TheShop(),
        device: const <String, Object>{});

    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    clock = clock.add(const Duration(minutes: 20));
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }

    expect(told, 1);
    await TheAppAsItStarts.letItRun(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await TheAppAsItStarts.outlastTheOpening(tester);
  });

  testWidgets('the shell says of when the prices are, until the shop answers',
      (WidgetTester tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(bottomNavigationBar: KeptCopyNote())));
    expect(find.byType(Text), findsNothing);

    HowFresh.showsTheCopyOf(noon);
    HowFresh.showsTheCopyOf(noon.add(const Duration(minutes: 3)));
    await tester.pump();
    expect(find.byType(Text), findsOneWidget);
    expect(HowFresh.shownSince.value, noon, reason: 'the oldest of them');

    HowFresh.shownSince.value = null;
    await tester.pump();
    expect(find.byType(Text), findsNothing);
  });

  test('the words for it are there in every language, with the time in them',
      () {
    for (final String language in <String>['ar', 'en']) {
      final Map<String, dynamic> words =
          jsonDecode(File('assets/language/$language.json').readAsStringSync())
              as Map<String, dynamic>;
      expect(words['prices_are_of'], contains('{time}'), reason: language);
    }
  });

  /// No test builds the dashboard (it needs the providers of the whole app), so what makes it ask is read as it is written.
  test('the dashboard asks again when the app is back, and carries the note',
      () {
    final String dashboard =
        File('lib/features/dashboard/screens/dashboard_screen.dart')
            .readAsStringSync();
    expect(dashboard, contains('HowFresh.isBack.addListener(_askAgain)'));
    expect(dashboard, contains('HowFresh.isBack.removeListener(_askAgain)'));
    expect(
        dashboard,
        matches(RegExp(
            r'void _askAgain\(\) \{[^}]*HomePage\.loadData\(true, isBack: true\);[^}]*getFlashDealList\(true, true\);')));
    expect(dashboard, contains('const KeptCopyNote()'));
  });

  test('a part of the home the merchant made is asked for again by its age',
      () async {
    final _Look look = _Look();
    final DynamicThemeController home =
        DynamicThemeController(dynamicThemeServiceInterface: look);
    addTearDown(home.dispose);
    const SectionSource source =
        SectionSource(kind: 'api', endpoint: '/api/v1/products/latest');

    await home.loadKeyedData('rail', source);
    await home.loadKeyedData('rail', source);
    expect(look.asked, 1);

    clock = noon.add(const Duration(minutes: 6));
    await home.loadKeyedData('rail', source);
    expect(look.asked, 2);
    expect(home.keyedData('rail')?.response?.data, 2);

    look.answers = false;
    clock = noon.add(const Duration(minutes: 12));
    await home.loadKeyedData('rail', source);
    expect(look.asked, 3);
    expect(home.keyedData('rail')?.response?.data, 2,
        reason: 'what was there stays');
  });
}

class _Look implements DynamicThemeServiceInterface {
  int asked = 0;
  bool answers = true;

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) async {
    asked++;
    return answers
        ? ApiResponseModel.withSuccess(
            Response<int>(requestOptions: RequestOptions(), data: asked))
        : ApiResponseModel.withError('no answer');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Another price each time it is asked.
class _Shop implements HttpClientAdapter {
  final List<String> asked = <String>[];
  bool isOutOfReach = false;
  bool refuses = false;
  int _price = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options.path);
    if (isOutOfReach) throw const SocketException('no connection');
    final bool isTheAge = options.path == '/api/v1/cash';
    if (!isTheAge && !refuses) _price++;

    return ResponseBody.fromString(
        jsonEncode(isTheAge ? 300000 : <String, int>{'price': _price}),
        refuses && !isTheAge ? 403 : 200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}
