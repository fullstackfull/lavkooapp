import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/auth/screens/otp_registration_screen.dart';
import 'package:syriapharmacy/features/auth/widgets/condition_check_box_widget.dart';
import 'package:syriapharmacy/features/auth/widgets/sign_up_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/checkout/screens/digital_payment_order_place_screen.dart';
import 'package:syriapharmacy/features/checkout/widgets/create_account_widget.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_decision.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/repositories/profile_repository.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service.dart';
import 'package:syriapharmacy/features/profile/screens/profile_screen1.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'app_screen_harness.dart';

/// Registration and the account page show the marketing choice and store it, in the app (A1-V6).
///
/// Each door is the app's own screen over its own controller, service and repository: a box is found by the sentence a customer reads,
/// tapped, and the form is sent; what is asserted is the body that left the app and the record this device keeps. The doors are the ways an
/// account is made here — the sign-up form, the form after a one-time code, the form after a sign-in provider and a guest's checkout that
/// opens an account — and the account page the menu opens.
const List<String> _channels = <String>['email', 'sms', 'whatsapp', 'push'];

final Map<String, dynamic> _asked = <String, dynamic>{
  'ask': true,
  'purpose': 'newsletter',
  'channels': _channels,
  'fields': <String, String>{
    for (final String channel in _channels)
      channel: 'marketing_consent_$channel',
  },
};

ConfigModel _config({bool asks = true}) =>
    ConfigModel.fromJson(<String, dynamic>{
      'country_code': 'SA',
      'marketing_consent': asks ? _asked : null,
    });

/// Every request that left the app, with the body it carried. Unless a test says otherwise it answers what a registration that made no
/// account answers, so no screen is left.
class _Server implements HttpClientAdapter {
  final List<RequestOptions> asked = <RequestOptions>[];

  /// What every other address answers.
  Map<String, dynamic> answer = <String, dynamic>{'message': 'not now'};

  /// What the account page's profile answers.
  Map<String, dynamic> profile = <String, dynamic>{};

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);

    return ResponseBody.fromString(
      jsonEncode(
          options.path.contains(AppConstants.customerUri) ? profile : answer),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  /// What the one request to [address] carried: its body, or its query for an address that is asked with one.
  Map<String, dynamic> bodyOf(String address) {
    final RequestOptions sent = asked.singleWhere(
        (RequestOptions options) => options.path.contains(address));

    return <String, dynamic>{
      ...sent.queryParameters,
      ...?sent.data as Map<dynamic, dynamic>?
    };
  }

  @override
  void close({bool force = false}) {}
}

/// The page of a gateway in the app's web view: it draws nothing, and [goTo] is the customer being sent on to an address.
class _GatewayPage extends WebViewPlatform {
  late NavigationRequestCallback _onNavigation;

  void goTo(String address) =>
      _onNavigation(NavigationRequest(url: address, isMainFrame: true));

  @override
  PlatformWebViewController createPlatformWebViewController(
          PlatformWebViewControllerCreationParams params) =>
      _GatewayController(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
          PlatformNavigationDelegateCreationParams params) =>
      _GatewayNavigation(
          params, (NavigationRequestCallback asked) => _onNavigation = asked);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
          PlatformWebViewWidgetCreationParams params) =>
      _GatewayWidget(params);
}

class _GatewayController extends PlatformWebViewController {
  _GatewayController(super.params) : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}
}

class _GatewayNavigation extends PlatformNavigationDelegate {
  _GatewayNavigation(super.params, this._listen) : super.implementation();

  final void Function(NavigationRequestCallback asked) _listen;

  @override
  Future<void> setOnNavigationRequest(
          NavigationRequestCallback onNavigationRequest) async =>
      _listen(onNavigationRequest);

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
      WebResourceErrorCallback onWebResourceError) async {}
}

class _GatewayWidget extends PlatformWebViewWidget {
  _GatewayWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The sheet of a placed order offers its invoice, which nothing here asks for.
class _NoOrderAskedAbout implements OrderDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// The app's router, for the controllers that leave a finished form through it. Wherever they go is not this file's business.
SingleChildWidget _wherever() {
  final GoRouter router = GoRouter(routes: <RouteBase>[
    GoRoute(
        path: '/:anywhere(.*)', builder: (_, __) => const SizedBox.shrink()),
  ]);
  addTearDown(router.dispose);

  return SingleChildBuilder(
      builder: (_, Widget? app) =>
          InheritedGoRouter(goRouter: router, child: app!));
}

Map<String, String> _choiceIn(Map<String, dynamic> body) => <String, String>{
      for (final MapEntry<String, dynamic> field in body.entries)
        if (field.key.startsWith('marketing_consent'))
          field.key: '${field.value}',
    };

/// The answer of a form whose e-mail box alone was ticked: a yes, and a no for each box that was shown and left empty.
const Map<String, String> _emailAlone = <String, String>{
  'marketing_consent_email': '1',
  'marketing_consent_sms': '0',
  'marketing_consent_whatsapp': '0',
  'marketing_consent_push': '0',
};

void main() {
  late _Server server;
  late SharedPreferences preferences;
  late List<SingleChildWidget> providers;
  late DioClient client;
  late CheckoutController checkout;
  late ProfileController profile;
  late List<String> joined;

  /// The font of the tests draws every letter as wide as it is high, so two rows of the sign-up form are too long in it and in no font a
  /// phone has. Every other complaint is the test's.
  void allowTheWidthOfTheTestFont() {
    final void Function(FlutterErrorDetails)? report = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (!details.exceptionAsString().contains('overflowed')) {
        report?.call(details);
      }
    };
    addTearDown(() => FlutterError.onError = report);
  }

  /// The app's own subscriber over its own record, joining and leaving nothing but these two lists.
  Future<void> listenToTheTopics() async {
    final MarketingConsentStore onThisDevice =
        MarketingConsentStore(await SharedPreferences.getInstance());
    joined = <String>[];
    di.sl
        .registerSingleton<StorefrontTopicSubscriber>(StorefrontTopicSubscriber(
      subscribeToTopic: (String topic) async => joined.add(topic),
      unsubscribeFromTopic: (_) async {},
      currentStorefront: () => StorefrontCountry.saudiArabia,
      availableStorefronts: () =>
          const <StorefrontCountry>[StorefrontCountry.saudiArabia],
      pushMarketingAllowed: (StorefrontCountry storefront) =>
          onThisDevice.allows(
              market: storefront.code, channel: 'push', purpose: 'broadcast'),
      enabled: true,
    ));
    addTearDown(di.sl.reset);
  }

  /// The decisions this device keeps for the storefront the account was made on, as the store that decides its topics reads them.
  Future<Map<String, String>> keptOnThisDevice() async {
    final MarketingConsentStore store =
        MarketingConsentStore(await SharedPreferences.getInstance());

    return <String, String>{
      for (final MarketingConsentDecision decision in store.history())
        decision.channel:
            '${decision.market} ${decision.purpose} ${decision.decision} ${decision.source}',
    };
  }

  Future<void> openTheShop() async {
    allowTheWidthOfTheTestFont();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    server = _Server();
    client = DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = server,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
    );
    profile = ProfileController(
        profileServiceInterface: ProfileService(
            profileRepositoryInterface: ProfileRepository(
                dioClient: client, sharedPreferences: preferences)));
    checkout = CheckoutController(
        checkoutServiceInterface: CheckoutService(
            checkoutRepositoryInterface:
                CheckoutRepository(dioClient: client)));
    providers = <SingleChildWidget>[
      _wherever(),
      ChangeNotifierProvider<AuthController>.value(
          value: AuthController(
              authServiceInterface: AuthService(
                  authRepoInterface: AuthRepository(
                      dioClient: client, sharedPreferences: preferences)))),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ChangeNotifierProvider<OrderDetailsController>.value(
          value: OrderDetailsController(
              orderDetailsServiceInterface: _NoOrderAskedAbout())),
    ];
  }

  Finder boxOf(String channel) =>
      find.text(words('en', 'marketing_consent_$channel'));

  /// Which boxes are ticked, read from what is drawn: the tick of a box that is not ticked is transparent.
  List<String> tickedBoxes(WidgetTester tester) => <String>[
        for (final String channel in _channels)
          if (tester
                  .widget<Icon>(find.descendant(
                      of: find.ancestor(
                          of: boxOf(channel), matching: find.byType(InkWell)),
                      matching: find.byIcon(Icons.done_rounded)))
                  .color !=
              Colors.transparent)
            channel,
      ];

  Future<void> tapOn(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(what);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> openSignUp(WidgetTester tester, {bool asks = true}) async {
    await openTheShop();
    await ScreenHarness.open(tester,
        screen: const Scaffold(
            body:
                SingleChildScrollView(child: SignUpWidget(fromLogout: false))),
        config: _config(asks: asks),
        providers: providers);
  }

  Future<void> sendSignUp(WidgetTester tester) async {
    final Finder fields = find.byType(TextFormField);
    final List<String> texts = <String>[
      'Sara', 'Ali', 'sara@example.test', '512345678', 'Passw0rd!',
      'Passw0rd!' //
    ];
    for (int index = 0; index < texts.length; index++) {
      await tester.enterText(fields.at(index), texts[index]);
    }
    await tapOn(
        tester,
        find
            .descendant(
                of: find.byType(ConditionCheckBox),
                matching: find.byType(InkWell))
            .first);
    await tapOn(tester, find.text(words('en', 'sign_up')).last);
    await settle(tester);
  }

  Future<void> openAfter(WidgetTester tester, String proved,
      {bool asks = true}) async {
    await openTheShop();
    await ScreenHarness.open(tester,
        screen: OtpRegistrationScreen(
            tempToken: 'a-token', userInput: proved, userName: 'Sara'),
        config: _config(asks: asks),
        providers: providers);
  }

  Future<void> sendAfter(WidgetTester tester, {String? phone}) async {
    if (phone != null) {
      await tester.enterText(find.byType(TextField).last, phone);
    }
    await tapOn(tester, find.text(words('en', 'done')));
    await settle(tester);
  }

  group('the sign-up form', () {
    testWidgets('shows the four boxes, none ticked, and stores the choice',
        (WidgetTester tester) async {
      await openSignUp(tester);
      expect(tickedBoxes(tester), isEmpty);

      await tapOn(tester, boxOf('email'));
      expect(tickedBoxes(tester), <String>['email']);
      await sendSignUp(tester);

      expect(
          _choiceIn(server.bodyOf(AppConstants.registrationUri)), _emailAlone);
    });

    testWidgets('of a shop that asks nothing shows no box and sends no field',
        (WidgetTester tester) async {
      await openSignUp(tester, asks: false);
      expect(boxOf('email'), findsNothing);
      await sendSignUp(tester);

      expect(_choiceIn(server.bodyOf(AppConstants.registrationUri)), isEmpty);
    });
  });

  group('the form after a one-time code', () {
    testWidgets('shows the four boxes, none ticked, and stores the choice',
        (WidgetTester tester) async {
      await openAfter(tester, '+966512345678');
      expect(tickedBoxes(tester), isEmpty);

      await tapOn(tester, boxOf('email'));
      expect(tickedBoxes(tester), <String>['email']);
      await sendAfter(tester);

      expect(
          _choiceIn(server.bodyOf(AppConstants.registerWithOtp)), _emailAlone);
    });

    testWidgets('of a shop that asks nothing sends what it always sent',
        (WidgetTester tester) async {
      await openAfter(tester, '+966512345678', asks: false);
      expect(boxOf('email'), findsNothing);
      await sendAfter(tester);

      expect(server.bodyOf(AppConstants.registerWithOtp).keys,
          <String>['name', 'email', 'phone']);
    });
  });

  group('the form after a sign-in provider', () {
    testWidgets('shows the four boxes, none ticked, and stores the choice',
        (WidgetTester tester) async {
      await openAfter(tester, 'sara@example.test');
      expect(tickedBoxes(tester), isEmpty);

      await tapOn(tester, boxOf('email'));
      await sendAfter(tester, phone: '512345678');

      expect(_choiceIn(server.bodyOf(AppConstants.registerWithSocialMedia)),
          _emailAlone);
    });

    testWidgets('of a shop that asks nothing sends what it always sent',
        (WidgetTester tester) async {
      await openAfter(tester, 'sara@example.test', asks: false);
      expect(boxOf('email'), findsNothing);
      await sendAfter(tester, phone: '512345678');

      expect(server.bodyOf(AppConstants.registerWithSocialMedia).keys,
          <String>['name', 'email', 'phone']);
    });
  });

  /// The device's own record decides its marketing topic, so an answer that reached only the server is one this device never acts on.
  group('the device keeps the answer an account was made with', () {
    const Map<String, String> pushAlone = <String, String>{
      'email': 'SA broadcast withdrawn registration',
      'sms': 'SA broadcast withdrawn registration',
      'whatsapp': 'SA broadcast withdrawn registration',
      'push': 'SA broadcast granted registration',
    };

    final Map<String, Future<void> Function(WidgetTester tester)> doors =
        <String, Future<void> Function(WidgetTester tester)>{
      'the sign-up form': (WidgetTester tester) async {
        await openSignUp(tester);
        await listenToTheTopics();
        await tapOn(tester, boxOf('push'));
      },
      'the form after a one-time code': (WidgetTester tester) async {
        await openAfter(tester, '+966512345678');
        await listenToTheTopics();
        await tapOn(tester, boxOf('push'));
      },
      'the form after a sign-in provider': (WidgetTester tester) async {
        await openAfter(tester, 'sara@example.test');
        await listenToTheTopics();
        await tapOn(tester, boxOf('push'));
      },
    };
    final Map<String, Future<void> Function(WidgetTester tester)> sent =
        <String, Future<void> Function(WidgetTester tester)>{
      'the sign-up form': sendSignUp,
      'the form after a one-time code': sendAfter,
      'the form after a sign-in provider': (WidgetTester tester) =>
          sendAfter(tester, phone: '512345678'),
    };

    for (final String door in doors.keys) {
      testWidgets('through $door', (WidgetTester tester) async {
        await doors[door]!(tester);
        server.answer = <String, dynamic>{'token': 'a-token', 'message': 'in'};
        await sent[door]!(tester);

        expect(await keptOnThisDevice(), pushAlone);
        expect(joined, contains('sixvalley_SA'));
      });

      testWidgets('and nothing when $door made no account',
          (WidgetTester tester) async {
        await doors[door]!(tester);
        await sent[door]!(tester);

        expect(await keptOnThisDevice(), isEmpty);
        expect(joined, isEmpty);
      });
    }
  });

  group('the checkout that opens an account', () {
    const Map<String, String> pushAlone = <String, String>{
      'marketing_consent_email': '0',
      'marketing_consent_sms': '0',
      'marketing_consent_whatsapp': '0',
      'marketing_consent_push': '1',
    };
    const Map<String, String> pushAloneOnThisDevice = <String, String>{
      'email': 'SA broadcast withdrawn registration',
      'sms': 'SA broadcast withdrawn registration',
      'whatsapp': 'SA broadcast withdrawn registration',
      'push': 'SA broadcast granted registration',
    };
    const Map<String, dynamic> placed = <String, dynamic>{
      'order_ids': <int>[100001],
      'new_user': true,
      'message': 'placed',
    };

    /// The block a guest is shown at the checkout, with its account box ticked unless [asksForAnAccount] says otherwise.
    Future<void> openTheCheckout(WidgetTester tester,
        {bool asks = true, bool asksForAnAccount = true}) async {
      await openTheShop();
      await ScreenHarness.open(tester,
          screen: Scaffold(
              body: SingleChildScrollView(
                  child: CreateAccountWidget(formKey: GlobalKey<FormState>()))),
          config: _config(asks: asks),
          providers: providers);
      await listenToTheTopics();
      di.sl.registerSingleton<DioClient>(client);
      if (asksForAnAccount) {
        await tapOn(tester, find.byType(Checkbox));
      }
    }

    Future<void> place(WidgetTester tester, {bool offline = false}) async {
      await tester.runAsync(() => checkout.placeOrder(
          callback: (bool _, String __, String ___, bool ____) {},
          addressID: '12',
          isfOffline: offline));
      await settle(tester);
    }

    Future<void> pay(WidgetTester tester) async {
      await tester.runAsync(() => checkout.digitalPaymentPlaceOrder(
          customerId: '7', addressId: '12', paymentMethod: 'a-gateway'));
      await tester.pump(const Duration(seconds: 5));
    }

    /// The payment page the app opens for [startedAt], and the customer coming back from the gateway to [address].
    Future<void> comeBackFromTheGateway(WidgetTester tester, String address,
        {String startedAt =
            '${AppConstants.baseUrl}/payment/a-gateway'}) async {
      final _GatewayPage page = _GatewayPage();
      WebViewPlatform.instance = page;
      unawaited(navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) =>
              DigitalPaymentScreen(url: startedAt, orderId: 'null'))));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      page.goTo(address);
      await settle(tester);
    }

    testWidgets('asks only once an account is asked for, and ticks nothing',
        (WidgetTester tester) async {
      await openTheCheckout(tester, asksForAnAccount: false);
      expect(find.byType(MarketingConsentBoxes), findsNothing);

      await tapOn(tester, find.byType(Checkbox));
      expect(tickedBoxes(tester), isEmpty);

      await tapOn(tester, boxOf('push'));
      expect(tickedBoxes(tester), <String>['push']);
    });

    for (final bool offline in <bool>[false, true]) {
      final String how = offline ? 'an offline payment' : 'cash on delivery';
      final String address =
          offline ? AppConstants.offlinePayment : AppConstants.orderPlaceUri;

      testWidgets('sends the choice with $how, and this device keeps it',
          (WidgetTester tester) async {
        await openTheCheckout(tester);
        await tapOn(tester, boxOf('push'));
        server.answer = placed;
        await place(tester, offline: offline);

        expect(_choiceIn(server.bodyOf(address)), pushAlone);
        expect(await keptOnThisDevice(), pushAloneOnThisDevice);
        expect(joined, contains('sixvalley_SA'));
      });

      testWidgets('keeps nothing when $how opened no account',
          (WidgetTester tester) async {
        await openTheCheckout(tester);
        await tapOn(tester, boxOf('push'));
        server.answer = <String, dynamic>{...placed, 'new_user': false};
        await place(tester, offline: offline);

        expect(await keptOnThisDevice(), isEmpty);
      });

      testWidgets('sends no field with $how when the shop asks nothing',
          (WidgetTester tester) async {
        await openTheCheckout(tester, asks: false);
        expect(boxOf('push'), findsNothing);
        server.answer = placed;
        await place(tester, offline: offline);

        expect(_choiceIn(server.bodyOf(address)), isEmpty);
        expect(await keptOnThisDevice(), isEmpty);
      });
    }

    testWidgets('sends no field for a guest who asks for no account',
        (WidgetTester tester) async {
      await openTheCheckout(tester);
      await tapOn(tester, boxOf('push'));
      await tapOn(tester, find.byType(Checkbox));
      server.answer = placed;
      await place(tester);

      expect(_choiceIn(server.bodyOf(AppConstants.orderPlaceUri)), isEmpty);
    });

    group('and is paid at a gateway', () {
      Future<void> startThePayment(WidgetTester tester) async {
        await openTheCheckout(tester);
        await tapOn(tester, boxOf('push'));
        server.answer = <String, dynamic>{
          'redirect_link': '${AppConstants.baseUrl}/payment/a-gateway'
        };
        await pay(tester);
      }

      testWidgets('sends the choice, which waits for the account to be opened',
          (WidgetTester tester) async {
        await startThePayment(tester);

        expect(
            _choiceIn(server.bodyOf(AppConstants.digitalPayment)), pushAlone);
        expect(await keptOnThisDevice(), isEmpty);
      });

      testWidgets('keeps it when the payment opened the account',
          (WidgetTester tester) async {
        await startThePayment(tester);
        await comeBackFromTheGateway(tester,
            '${AppConstants.baseUrl}/payment-success?new_user=1&token=a-token');

        expect(await keptOnThisDevice(), pushAloneOnThisDevice);
        expect(joined, contains('sixvalley_SA'));
      });

      testWidgets('keeps nothing when the payment opened none, or failed',
          (WidgetTester tester) async {
        await startThePayment(tester);
        await comeBackFromTheGateway(tester,
            '${AppConstants.baseUrl}/payment-success?new_user=0&token=a-token');
        await comeBackFromTheGateway(
            tester, '${AppConstants.baseUrl}/payment-fail?new_user=1');

        expect(await keptOnThisDevice(), isEmpty);
      });

      testWidgets('keeps it when the server says a MyFatoorah payment is paid',
          (WidgetTester tester) async {
        await startThePayment(tester);
        server.answer = <String, dynamic>{
          'reference': 'r-1',
          'status': 'paid',
          'is_final': true,
          'paid': true,
          'order_ids': <int>[100001],
        };
        await comeBackFromTheGateway(tester,
            '${AppConstants.baseUrl}/payment/myfatoorah/callback?reference=r-1',
            startedAt: '${AppConstants.baseUrl}/payment/myfatoorah/pay');

        expect(await keptOnThisDevice(), pushAloneOnThisDevice);
      });
    });
  });

  group('the account page', () {
    late List<Map<String, String>> saved;

    /// The page as the menu opens it, for a customer who holds [held], over the profile the server answered.
    Future<void> openTheAccountPage(WidgetTester tester,
        {List<String> held = const <String>['sms'], bool asks = true}) async {
      await openTheShop();
      saved = <Map<String, String>>[];
      server.profile = <String, dynamic>{
        'id': 7,
        'f_name': 'Sara',
        'l_name': 'Ali',
        'phone': '+966512345678',
        'email': 'sara@example.test',
        'marketing_consent': <String, bool>{
          for (final String channel in _channels)
            channel: held.contains(channel),
        },
      };
      di.sl.registerSingleton<StorefrontTopicSubscriber>(
          StorefrontTopicSubscriber(
        subscribeToTopic: (_) async {},
        unsubscribeFromTopic: (_) async {},
        currentStorefront: () => StorefrontCountry.saudiArabia,
        availableStorefronts: () =>
            const <StorefrontCountry>[StorefrontCountry.saudiArabia],
        pushMarketingAllowed: (_) => false,
        enabled: false,
      ));
      addTearDown(di.sl.reset);
      await ScreenHarness.open(tester,
          screen: const SizedBox(),
          config: _config(asks: asks),
          providers: providers);
      await tester.runAsync(() =>
          profile.getUserInfo(tester.element(find.byType(SizedBox).first)));
      Navigator.of(tester.element(find.byType(SizedBox).first)).push(
          MaterialPageRoute<void>(builder: (_) => const ProfileScreen1()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    }

    Future<void> save(WidgetTester tester) => http.runWithClient(
          () async {
            await tapOn(tester, find.text(words('en', 'update_profile')));
            await settle(tester);
          },
          () => MockClient.streaming(
              (http.BaseRequest request, http.ByteStream body) async {
            saved.add((request as http.MultipartRequest).fields);

            return http.StreamedResponse(
                Stream<List<int>>.value(utf8.encode('{"message": "saved"}')),
                200);
          }),
        );

    testWidgets('shows what the customer holds, and stores a change of it',
        (WidgetTester tester) async {
      await openTheAccountPage(tester);
      expect(tickedBoxes(tester), <String>['sms']);

      await tapOn(tester, boxOf('sms'));
      await tapOn(tester, boxOf('email'));
      expect(tickedBoxes(tester), <String>['email']);
      await save(tester);

      expect(_choiceIn(saved.single), _emailAlone,
          reason: 'the no of a channel that was held is a withdrawal');
      final MarketingConsentStore onThisDevice =
          MarketingConsentStore(await SharedPreferences.getInstance());
      expect(
          onThisDevice.allows(
              market: 'SA', channel: 'email', purpose: 'broadcast'),
          isTrue,
          reason: 'the device keeps the same answer');
    });

    testWidgets('sends no answer for a customer who touched no box',
        (WidgetTester tester) async {
      await openTheAccountPage(tester);
      await tester.enterText(find.byType(TextField).first, 'Noura');
      await save(tester);

      expect(saved.single['f_name'], 'Noura');
      expect(_choiceIn(saved.single), isEmpty);
    });

    testWidgets('keeps what is being typed when a box is ticked',
        (WidgetTester tester) async {
      await openTheAccountPage(tester);
      await tester.enterText(find.byType(TextField).first, 'Noura');
      await tapOn(tester, boxOf('email'));
      await save(tester);

      expect(saved.single['f_name'], 'Noura');
      expect(saved.single['marketing_consent_email'], '1');
    });

    testWidgets('of a shop that asks nothing shows no box',
        (WidgetTester tester) async {
      await openTheAccountPage(tester, asks: false);

      expect(find.byType(ProfileScreen1), findsOneWidget);
      expect(find.byType(MarketingConsentBoxes), findsOneWidget);
      expect(boxOf('email'), findsNothing);
    });
  });
}
