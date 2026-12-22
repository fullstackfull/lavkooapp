import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/light_theme.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/app_localization.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

Map<String, dynamic> _languageFile(String code) =>
    json.decode(File('assets/language/$code.json').readAsStringSync())
        as Map<String, dynamic>;

class _FileLocalization extends AppLocalization {
  _FileLocalization(super.locale)
      : _values = _languageFile(locale.languageCode);

  final Map<String, dynamic> _values;

  @override
  String? translate(String? key) => _values[key] as String?;
}

class _FileLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalization> {
  const _FileLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(_FileLocalization(locale));

  @override
  bool shouldReload(_FileLocalizationsDelegate old) => false;
}

/// A server that answers nothing: the storefronts are written straight into the store, as the chooser finds them.
class _NoServer implements StorefrontServiceInterface {
  @override
  Future<bool> refreshStorefronts() async => false;
}

/// A switcher that answers as scripted and says what it was asked, so what the sheet does with the answer is what is under test.
class _ScriptedSwitcher extends StorefrontSwitcher {
  _ScriptedSwitcher(StorefrontController controller)
      : super(
          storefrontController: controller,
          applyHeaders: () {},
          changeNotifier: StorefrontChangeNotifier(
            clearHttpCache: (String code) {},
            clearLocalCache: (String code) async {},
            isSignedIn: () => false,
            enabled: true,
          ),
        );

  StorefrontSwitch answer = StorefrontSwitch.switched;
  final List<String> asked = <String>[];

  @override
  Future<StorefrontSwitch> switchTo(StorefrontCountry storefront) async {
    asked.add(storefront.code);

    return answer;
  }
}

/// J-02.5: after the switch the customer LANDS on the home route — driven through the real router.
///
/// `storefront_chooser_sheet_test` pumps the sheet with a stub callback and proves the sheet calls it, which is the sheet's half. The
/// other half is the callback the app itself passes, inside `StorefrontChooserSheet.show`, and the navigation it performs: nobody had
/// run it. It matters because of WHICH navigation it is. Everything the customer had open belongs to the storefront they just left — a
/// product of a catalogue that is no longer theirs, a cart that was dropped, a policy of another country — so the switch does not push
/// the home screen on top of that stack, it REPLACES the stack (`pushNamedAndRemoveUntil`, which is `context.go` in GoRouter). A push
/// would leave every one of those screens one back-gesture away, and a reviewer reading the call site cannot tell the difference between
/// the two actions by looking at the name.
///
/// So this stands up a real GoRouter on the app's own navigator key, opens the sheet the way the settings screen opens it, chooses
/// another market and reads where the app ended up and what is left behind it.
void main() {
  late SharedPreferences preferences;
  late StorefrontController controller;
  late _ScriptedSwitcher switcher;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    await StoredStorefronts(preferences).save(<StorefrontCountry>[
      StorefrontCountry.saudiArabia,
      StorefrontCountry.unitedArabEmirates,
    ]);
    controller = StorefrontController(
      storefrontServiceInterface: _NoServer(),
      storefrontChoice: StorefrontChoice(preferences, enabled: true),
    );
    switcher = _ScriptedSwitcher(controller);
    StorefrontScope.publish(StorefrontCountry.saudiArabia.code);
  });

  tearDown(() => StorefrontScope.publish(null));

  /// The app as a customer standing in the settings finds it: a router with a home route and a settings route, and the sheet opened the
  /// way `StorefrontChooserSheet.show` opens it — including the callback it passes, which is what is under test.
  Future<void> openTheSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<StorefrontController>.value(value: controller),
          ChangeNotifierProvider<ThemeController>.value(
              value: ThemeController(sharedPreferences: preferences)),
          Provider<StorefrontSwitcher>.value(value: switcher),
        ],
        child: MaterialApp.router(
          theme: light(),
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            _FileLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          routerConfig: GoRouter(
            navigatorKey: navigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                builder: (BuildContext context, GoRouterState state) =>
                    Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => StorefrontChooserSheet.show(context),
                      child: const Text('the settings screen'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: RouterHelper.dashboardScreen,
                builder: (BuildContext context, GoRouterState state) => Text(
                    'the home screen, page ${state.uri.queryParameters['page']}'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('the settings screen'), findsOneWidget);
  }

  Future<void> chooseTheEmirates(WidgetTester tester) async {
    await tester.tap(find.text('the settings screen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StorefrontChooserSheet.nameOf(
        tester.element(find.byType(CustomButton)),
        StorefrontCountry.unitedArabEmirates.code)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CustomButton));
    await tester.pumpAndSettle();
  }

  testWidgets('choosing another market lands the customer on the home route',
      (WidgetTester tester) async {
    await openTheSettings(tester);

    await chooseTheEmirates(tester);

    expect(switcher.asked, <String>['AE'],
        reason: 'the switch itself was asked for');
    expect(find.text('the home screen, page home'), findsOneWidget,
        reason:
            'the customer is left looking at the market they chose, on its home screen');
  });

  testWidgets('and nothing of the market they left is left behind it',
      (WidgetTester tester) async {
    await openTheSettings(tester);

    await chooseTheEmirates(tester);

    expect(find.text('the settings screen'), findsNothing,
        reason: 'the sheet closed and the screen under it went with it');
    expect(navigatorKey.currentState?.canPop(), isFalse,
        reason:
            'a push would leave every screen of the previous market one back-gesture away: the stack is replaced, not pushed onto');
  });

  testWidgets(
      'a switch the app decides is no change closes the sheet and moves nowhere',
      (WidgetTester tester) async {
    switcher.answer = StorefrontSwitch.unchanged;
    await openTheSettings(tester);

    await chooseTheEmirates(tester);

    expect(find.text('the settings screen'), findsOneWidget,
        reason: 'the customer is left where they were');
    expect(find.textContaining('the home screen'), findsNothing);
  });

  testWidgets(
      'a switch that failed keeps the customer on the sheet and moves nowhere',
      (WidgetTester tester) async {
    switcher.answer = StorefrontSwitch.failed;
    await openTheSettings(tester);

    await chooseTheEmirates(tester);

    expect(find.textContaining('the home screen'), findsNothing,
        reason:
            'a failed switch must not land the customer on the home screen of a market they are not on');
    expect(find.byType(CustomButton), findsOneWidget,
        reason: 'the sheet is still open, so they can try again');
  });
}
