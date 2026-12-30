import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/blog/screens/blog_screen.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:webview_flutter/webview_flutter.dart' show NavigationDecision;

import 'a_gateway_page.dart';
import 'app_screen_harness.dart';

void main() {
  testWidgets(
      'a page of the magazine opens in the app, a foreign one outside of it',
      (WidgetTester tester) async {
    final List<String> outside = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (MethodCall call) async {
      outside.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      return true;
    });
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final GatewayPage page = GatewayPage.ofTheApp();
    await ScreenHarness.open(tester,
        screen: const BlogScreen(url: '${AppConstants.baseUrl}/app/blog'),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<LocalizationController>(
              create: (_) => LocalizationController(
                  sharedPreferences: preferences, dioClient: null)),
        ]);

    expect(await page.goTo('${AppConstants.baseUrl}/app/blog/a-page'),
        NavigationDecision.navigate);
    expect(await page.goTo('about:blank'), NavigationDecision.navigate);
    expect(outside, isEmpty);

    for (final String elsewhere in <String>[
      'https://elsewhere.example/app/blog',
      '${AppConstants.baseUrl}.example/app/blog',
      'tel:+123',
    ]) {
      expect(await page.goTo(elsewhere), NavigationDecision.prevent,
          reason: elsewhere);
      expect(outside.removeLast(), elsewhere);
    }
  });
}
