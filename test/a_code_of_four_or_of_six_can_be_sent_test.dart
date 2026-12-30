import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/screens/otp_verification_screen.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import 'app_screen_harness.dart';
import 'the_apps_letters.dart';
import 'the_whole_app.dart';

/// The page a code is written on, for an address and for a file that was bought.
void main() {
  setUpAll(readTheAppsLetters);

  for (final (String of, bool isOfAFile, String path)
      in const <(String, bool, String)>[
    ('an address', false, 'verify-email'),
    ('a bought file', true, 'digital-product-download-otp-verify'),
  ]) {
    for (final String code in const <String>['1234', '123456']) {
      testWidgets(
          'a code of ${code.length} for $of${isOfAFile || code.length == 6 ? '' : ' waits for the rest'}',
          (tester) async {
        final TheWholeApp app = await TheWholeApp.of(tester,
            config: shopConfig()
              ..customerVerification = CustomerVerification(
                  status: 1, phone: 1, email: 1, firebase: 0));
        await ScreenHarness.open(tester,
            screen: VerificationScreen('sara@example.test', FromPage.login,
                fromDigitalProduct: isOfAFile, orderId: 7),
            screenSize: const Size(390, 1400),
            providers: app.providers);
        await tester.enterText(find.byType(EditableText), code);
        await tester.pump(const Duration(seconds: 1));
        app.shop
          ..asked.clear()
          ..isOutOfReach = true;
        await tester.tap(find.byType(CustomButton));
        await TheWholeApp.letItRun(tester);

        final String asked = app.shop.asked
            .where((one) => one.uri.path.contains(path))
            .map((one) => '${one.uri} ${one.data}')
            .join();
        expect(
            asked,
            isOfAFile || code.length == 6
                ? contains(code)
                : isNot(contains(code)),
            reason: 'half a code of six would count as a wrong try');
        await tester.pump(const Duration(seconds: 10));
      });
    }
  }
}
