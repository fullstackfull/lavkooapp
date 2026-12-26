import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';

/// What goes on by itself costs a page nothing once it has been scrolled away.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  for (final (type, settings) in const [
    ('hero_banner', {'autoplay': true, 'ken_burns': true}),
    ('promotional_banner', {'style': 'swipe', 'autoplay': true}),
    ('product_slider', {'style': 'carousel', 'autoplay': true}),
  ]) {
    testWidgets('$type stands still out of sight, and goes on when it is back',
        (tester) async {
      Future<bool> moves() async {
        for (var second = 0; second < 40; second++) {
          await tester.pump(const Duration(milliseconds: 500));
          if (tester.binding.transientCallbackCount > 0) return true;
        }
        return false;
      }

      await draw(tester, aSection(type, settings: settings), below: 3000);
      expect(await moves(), isTrue, reason: 'it goes on while it is seen');

      final page = tester.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(page.position.maxScrollExtent);
      // What was under way comes to its end.
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(await moves(), isFalse, reason: 'nobody sees it');

      page.position.jumpTo(0);
      await tester.pump();
      expect(await moves(), isTrue, reason: 'it is seen again');

      await draw(tester, aSection(type, settings: settings), isReduced: true);
      await tester.pump(const Duration(seconds: 2));
      expect(await moves(), isFalse, reason: 'less movement was asked for');
      await leave(tester);
    });
  }
}
