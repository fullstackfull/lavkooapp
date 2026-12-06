import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// d:376, the clause that was buildable: the customer reads the SERVER's refusal, not only the app's own sentence.
///
/// `GET /api/v1/storefronts` carries a `stop_message` for every market it reports as paused -- the words whoever paused it wrote for its
/// customers, in the language of the request, or a default the server itself supplies when they wrote none
/// (`StorefrontListing::lifecycleOf`). The app has parsed it onto `StorefrontCountry.stopMessage` and exposed it as
/// `StorefrontController.currentEntry` since J-08, and `StorefrontMaintenanceScreen` has shown it since then. The browse-only notice did
/// not: it showed `getTranslated('storefront_browse_only_notice')` and nothing else, which is what the card recorded as
/// *"no case puts the SERVER's own refusal text on a screen"*.
///
/// Every case here goes through the real path: a server that answers a list, `StoredStorefronts` writing it as the device really stores
/// it, and `StorefrontController.refresh()`. Nothing sets `currentEntry` or a message by hand, and the app's own words are read out of
/// `assets/language/*.json` rather than repeated here, so a string changed in one place and not the other is red.
class _ServerAnswering implements StorefrontServiceInterface {
  _ServerAnswering(this._preferences, this.answer);

  final SharedPreferences _preferences;

  /// Mutable, so a SECOND answer can arrive while the notice is on screen: that is what tells a `watch` from a `read`.
  List<StorefrontCountry> answer;

  @override
  Future<bool> refreshStorefronts() async {
    await StoredStorefronts(_preferences).save(answer);

    return true;
  }
}

/// A Kuwaiti market as the server would list it, stopped in [stopMode] with [stopMessage].
StorefrontCountry kuwait({
  bool sellable = false,
  String? stopMode = StorefrontCountry.browseOnlyMode,
  String? stopMessage,
}) =>
    StorefrontCountry(
      code: 'KW',
      path: 'kw',
      currency: 'KWD',
      sellable: sellable,
      stopMode: stopMode,
      stopMessage: stopMessage,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The controller a customer on Kuwait has after the server answered [listed], over the preferences the app really uses.
  Future<(StorefrontController, _ServerAnswering)> onKuwaitAfter(
      List<StorefrontCountry> listed) async {
    SharedPreferences.setMockInitialValues(
        <String, Object>{AppConstants.storefrontCountry: 'KW'});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final _ServerAnswering server = _ServerAnswering(preferences, listed);

    final StorefrontController controller = StorefrontController(
      storefrontServiceInterface: server,
      storefrontChoice: StorefrontChoice(preferences, enabled: true),
    );

    await controller.refresh();

    return (controller, server);
  }

  Future<void> pump(
    WidgetTester tester, {
    StorefrontController? controller,
    String language = 'en',
    bool enabled = true,
  }) async {
    final Widget notice = MaterialApp(
      locale: Locale(language),
      supportedLocales: <Locale>[Locale(language)],
      localizationsDelegates: appLocalizations,
      home: Scaffold(body: StorefrontBrowseOnlyNotice(enabled: enabled)),
    );

    await tester.pumpWidget(controller == null
        ? notice
        : ChangeNotifierProvider<StorefrontController>.value(
            value: controller, child: notice));
    await tester.pump();
  }

  testWidgets('the customer reads the words whoever paused the market wrote',
      (WidgetTester tester) async {
    const String theirs =
        'Kuwait is open for browsing until our licence renews on the 12th.';
    final (StorefrontController controller, _) =
        await onKuwaitAfter(<StorefrontCountry>[
      kuwait(stopMessage: theirs),
    ]);

    await pump(tester, controller: controller);

    expect(find.text(theirs), findsOneWidget,
        reason:
            'the server said why this market is not selling and the customer is the person that was written for');
    expect(
        find.text(words('en', 'storefront_browse_only_notice')), findsNothing,
        reason:
            'the app\'s generic sentence is what it says when nobody has said anything, not as well as');
  });

  testWidgets('the server\'s message is shown verbatim, not looked up',
      (WidgetTester tester) async {
    const String theirs = 'storefront_browse_only_notice';
    final (StorefrontController controller, _) =
        await onKuwaitAfter(<StorefrontCountry>[
      kuwait(stopMessage: theirs),
    ]);

    await pump(tester, controller: controller);

    expect(find.text(theirs), findsOneWidget,
        reason:
            'a server message that happens to read like a translation key is still the server\'s message: it is text for a '
            'customer, and putting it through getTranslated would silently replace what an operator wrote');
  });

  testWidgets('an Arabic market\'s message is not re-translated',
      (WidgetTester tester) async {
    const String theirs = 'الكويت متاحة للتصفح فقط حتى إشعار آخر.';
    final (StorefrontController controller, _) =
        await onKuwaitAfter(<StorefrontCountry>[
      kuwait(stopMessage: theirs),
    ]);

    await pump(tester, controller: controller, language: 'ar');

    expect(find.text(theirs), findsOneWidget,
        reason:
            'the server answers in the language of the request, so the app shows what came back');
    expect(
        find.text(words('ar', 'storefront_browse_only_notice')), findsNothing);
  });

  testWidgets(
      'the app\'s own sentence is what a market listed active but not sellable gets',
      (WidgetTester tester) async {
    final (StorefrontController controller, _) =
        await onKuwaitAfter(<StorefrontCountry>[
      kuwait(stopMode: null),
    ]);

    await pump(tester, controller: controller);

    expect(
        find.text(words('en', 'storefront_browse_only_notice')), findsOneWidget,
        reason:
            'the server attaches stop_mode, stop_message, stop_until and redirect_to to a PAUSED market only, so a market it '
            'lists as active and not sellable carries no message at all -- which is the live case for this fallback, not a '
            'theoretical one');
  });

  testWidgets(
      'and what a blank message gets, because the parser drops it before the notice ever sees it',
      (WidgetTester tester) async {
    final (StorefrontController controller, _) =
        await onKuwaitAfter(<StorefrontCountry>[
      kuwait(stopMessage: '   '),
    ]);

    await pump(tester, controller: controller);

    // The mechanism, asserted and not assumed: the notice does not trim, it RELIES on `StorefrontCountry._text` trimming and answering
    // null for an empty string on the way back out of `StoredStorefronts`. A mutation that removed a trim from the WIDGET survived this
    // case until this line was here, because the widget's trim could never fire -- so what is pinned is the guarantee the widget
    // depends on. A parser that stopped trimming turns this red rather than emptying the card on a customer.
    expect(controller.currentEntry?.stopMessage, isNull,
        reason:
            'a message of nothing but spaces must not survive the round trip through the device\'s own storage');
    expect(
        find.text(words('en', 'storefront_browse_only_notice')), findsOneWidget,
        reason: 'a blank card is worse than a generic sentence');
  });

  testWidgets('and what a customer gets before the server has answered at all',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(
        <String, Object>{AppConstants.storefrontCountry: 'KW'});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final StorefrontController controller = StorefrontController(
      storefrontServiceInterface: NoStorefrontServer(),
      storefrontChoice: StorefrontChoice(preferences, enabled: true),
    );

    await pump(tester, controller: controller);

    expect(find.text(words('en', 'storefront_browse_only_notice')),
        findsOneWidget);
  });

  testWidgets('a newer answer changes what the customer is reading',
      (WidgetTester tester) async {
    const String first = 'Kuwait is browsing only while we move warehouse.';
    const String second = 'Kuwait reopens for orders on Sunday morning.';
    final (StorefrontController controller, _ServerAnswering server) =
        await onKuwaitAfter(<StorefrontCountry>[kuwait(stopMessage: first)]);

    await pump(tester, controller: controller);
    expect(find.text(first), findsOneWidget);

    server.answer = <StorefrontCountry>[kuwait(stopMessage: second)];
    await controller.refresh();
    await tester.pump();

    expect(find.text(second), findsOneWidget,
        reason:
            'the notice listens, so an operator who rewrites the message does not have to wait for the customer to restart the app');
    expect(find.text(first), findsNothing);
  });

  testWidgets('a dark build does not even look for a controller',
      (WidgetTester tester) async {
    await pump(tester, enabled: false);

    expect(
        find.text(words('en', 'storefront_browse_only_notice')), findsOneWidget,
        reason:
            'no provider is above this one, so a build with storefronts off that READ the controller would have thrown '
            'ProviderNotFoundException and taken the cart screen down with it');
  });
}
