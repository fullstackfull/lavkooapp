import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/repositories/splash_repository.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

const String storefrontsUri = '/api/v1/storefronts';

/// The shop as the network shows it to a phone: the config, the list of storefronts, and nothing else. The shop is closed for
/// maintenance, so the app's own start ends on the maintenance screen, which is the one screen it can end on that asks for nothing.
class TheShop implements HttpClientAdapter {
  final List<RequestOptions> asked = <RequestOptions>[];

  /// A phone with no network: nothing it asks is answered.
  bool outOfReach = false;

  /// What else the shop says of itself in its config.
  Map<String, Object?> get more => const <String, Object?>{};

  /// Whether the shop is open, so that the start goes on to the page it leads to.
  bool isOpen = false;

  /// What the switch of the panel says, and null for a server that does not know the question.
  bool? sellsInSeveralCountries;

  int get timesAskedForTheStorefronts => asked
      .where((RequestOptions request) => request.path.contains(storefrontsUri))
      .length;

  /// Every key the server's recorded answer holds, and the two markets the other way round from what this build knows on its own: it would
  /// sell in Saudi Arabia and only show Kuwait, so what the app holds afterwards can only have come from here.
  static const Map<String, Object?> listOfStorefronts = <String, Object?>{
    'enabled': true,
    'default_country': 'SA',
    'storefronts': <Object?>[
      <String, Object?>{
        'country': 'SA',
        'path': 'sa',
        'currency': 'SAR',
        'is_default': true,
        'sellable': false,
        'state': 'active',
        'languages': <String>[],
        'default_language': null,
        'direction': 'ltr',
      },
      <String, Object?>{
        'country': 'KW',
        'path': 'kw',
        'currency': 'KWD',
        'is_default': false,
        'sellable': true,
        'state': 'active',
        'languages': <String>[],
        'default_language': null,
        'direction': 'ltr',
      },
    ],
  };

  static const Map<String, Object?> config = <String, Object?>{
    'system_default_currency': 1,
    'currency_symbol_position': 'left',
    'currency_list': <Object?>[
      <String, Object?>{
        'id': 1,
        'code': 'SAR',
        'symbol': 'SR',
        'exchange_rate': 3.75,
      },
    ],
    'maintenance_mode': <String, Object?>{
      'maintenance_status': 1,
      'selected_maintenance_system': <String, Object?>{'user_app': 1},
    },
  };

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    if (outOfReach) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'no network');
    }

    return ResponseBody.fromString(
      jsonEncode(options.path.contains(storefrontsUri)
          ? listOfStorefronts
          : options.path.contains(AppConstants.configUri)
              ? <String, Object?>{
                  ...config,
                  if (isOpen) 'maintenance_mode': null,
                  ...more,
                  if (sellsInSeveralCountries != null)
                    'sells_in_several_countries': sellsInSeveralCountries,
                }
              : const <String, Object?>{}),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The app started on a phone: `MyApp` as `main()` runs it, over its own controllers, services and repositories, with the network, the
/// device store and the local database of a test. What `main()` provides and the start does not reach is left out, so a start that came to
/// need another controller fails here by the name of it.
class TheAppAsItStarts {
  TheAppAsItStarts._(this.storefronts, this.switcher, this.client);

  final StorefrontController storefronts;
  final StorefrontSwitcher switcher;
  final DioClient client;

  /// Starts the app on [shop], from a link when [fromLink] is one, by the touch of a push when [push] is. The device keeps what it held unless [device] says what it holds, and
  /// its local database is empty unless [kept] is the one of an earlier start.
  static Future<TheAppAsItStarts> on(
    WidgetTester tester,
    TheShop shop, {
    String? fromLink,
    NotificationBody? push,
    Map<String, Object>? device,
    AppDatabase? kept,
  }) async {
    if (device != null) {
      SharedPreferences.setMockInitialValues(device);
    }
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    StorefrontConfig.openWith(preferences);
    final AppDatabase database = kept ?? anEmptyDatabase();
    addTearDown(() async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      StorefrontConfig.openWith(await SharedPreferences.getInstance());
      StorefrontScope.publish(null);
    });
    _answerForTheRadioOfThePhone(tester);

    final DioClient client = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = shop,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
    );
    final StorefrontController storefronts = StorefrontController(
      storefrontServiceInterface: StorefrontService(
          storefrontRepositoryInterface: StorefrontRepository(
              dioClient: client, sharedPreferences: preferences)),
      storefrontChoice: StorefrontChoice(preferences),
    );
    final StorefrontSwitcher switcher = StorefrontSwitcher(
      storefrontController: storefronts,
      applyHeaders: () => client.updateHeader(null, null),
      changeNotifier: StorefrontChangeNotifier(
          clearHttpCache: (_) {},
          clearLocalCache: (_) async {},
          isSignedIn: () => false),
    );

    // A phone that starts the app has read none of its files yet; what a start before this one read does not answer here.
    rootBundle.clear();
    // The router is the app's and lives as long as the app does; a phone that starts the app starts it at the splash, or where its link
    // leads.
    RouterHelper.goRoutes.go(fromLink ?? RouterHelper.splashScreen);

    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<SplashController>(
            create: (_) => SplashController(
                splashServiceInterface: SplashService(
                    splashRepositoryInterface: SplashRepository(
                        dioClient: client, sharedPreferences: preferences)),
                localDatabase: database)),
        ChangeNotifierProvider<AuthController>(
            create: (_) => AuthController(
                authServiceInterface: AuthService(
                    authRepoInterface: AuthRepository(
                        dioClient: client, sharedPreferences: preferences)))),
        ChangeNotifierProvider<ThemeController>(
            create: (_) => ThemeController(sharedPreferences: preferences)),
        ChangeNotifierProvider<ExperienceController>(
            create: (_) =>
                ExperienceController(sharedPreferences: preferences)),
        ChangeNotifierProvider<LocalizationController>(
            create: (_) => LocalizationController(
                sharedPreferences: preferences, dioClient: client)),
        ChangeNotifierProvider<StorefrontController>.value(value: storefronts),
        Provider<StorefrontSwitcher>.value(value: switcher),
      ],
      child: MyApp(body: push, route: fromLink),
    ));
    await letItRun(tester);

    return TheAppAsItStarts._(storefronts, switcher, client);
  }

  static AppDatabase anEmptyDatabase() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final AppDatabase database =
        AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    return database;
  }

  /// The start waits on the local database and on the network, which run outside the clock of a test, and on the opening, which runs on it.
  static Future<void> letItRun(WidgetTester tester) async {
    for (int turn = 0; turn < 20; turn++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The splash keeps a timer of twenty seconds against an opening that never ends; a test may not finish before it has.
  static Future<void> outlastTheOpening(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 21));

  static void _answerForTheRadioOfThePhone(WidgetTester tester) =>
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
          const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
          MockStreamHandler.inline(
              onListen: (_, MockStreamHandlerEventSink events) =>
                  events.success(<String>['wifi'])));
}
