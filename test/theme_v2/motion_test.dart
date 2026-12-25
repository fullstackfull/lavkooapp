import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'worn.dart';

/// The phone speaks first, then the shopper, then the theme.
void main() {
  Future<LavkooMotion> motionIn(WidgetTester tester, LavkooLook? look,
      {bool isReduced = false}) async {
    late LavkooMotion motion;
    await tester.pumpWidget(wearing(
      look,
      Builder(builder: (context) {
        motion = LavkooMotion.of(context);
        return const SizedBox();
      }),
      isReduced: isReduced,
    ));
    return motion;
  }

  testWidgets('a phone that asks for less wins over everything',
      (tester) async {
    final chosen = experienceOf({
      'motion': {'level': 'off'}
    }).movingAs('enhanced');
    final look = LavkooLook(chosen, Brightness.light);

    expect((await motionIn(tester, look)).duration.inMilliseconds, 504);

    final reduced = await motionIn(tester, look, isReduced: true);
    expect(reduced.distance, 0);
    expect(reduced.continuous, isFalse);
    expect(reduced.sharedImages, isFalse);
    expect(
        reduced.duration, lessThanOrEqualTo(const Duration(milliseconds: 120)));
  });

  testWidgets('a page that says nothing of a look moves as the app\'s own does',
      (tester) async {
    expect((await motionIn(tester, null)).duration,
        LavkooMotion.measured(Experience.signature.motion).duration);
  });

  test(
      'the shopper\'s choice is above the theme\'s, is kept, and can be undone',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final controller = ExperienceController(sharedPreferences: preferences)
      ..take(experienceOf({
        'motion': {'level': 'elegant'}
      }))
      ..chooseMotion('off');
    expect(controller.experience.motion.level, 'off');

    final reopened = ExperienceController(sharedPreferences: preferences);
    expect(reopened.motionLevel, 'off');
    expect(reopened.experience.motion.level, 'off');

    reopened.chooseMotion(null);
    expect(reopened.experience.motion.level, 'elegant');
    expect(ExperienceController(sharedPreferences: preferences).motionLevel,
        isNull);
  });

  test('the published look is kept for the next launch, and a draft is not',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    ExperienceController open() =>
        ExperienceController(sharedPreferences: preferences);
    final published = experienceOf({
      'shape': {'radius_card': 8}
    });

    expect(open().experience, Experience.signature,
        reason: 'the first launch wears the look the app holds');

    open().take(published, isDraft: true);
    expect(open().experience, Experience.signature);

    open().take(published);
    expect(open().experience, published);

    preferences.setString('lavkoo_look', 'not a look');
    expect(open().experience, Experience.signature);
  });

  test('what the shopper chose of light and dark stands above the shop',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final theme = ThemeController(sharedPreferences: preferences);
    ExperienceAppearance shop(String mode, {bool toggle = true}) =>
        experienceOf({
          'appearance': {'color_mode': mode, 'allow_toggle': toggle}
        }).appearance;

    theme.followShop(shop('dark'));
    expect(theme.darkTheme, isTrue, reason: 'nothing chosen: the shop\'s');

    theme.toggleTheme();
    theme.followShop(shop('dark'));
    expect(theme.darkTheme, isFalse, reason: 'chosen light');
    expect(preferences.getBool(AppConstants.theme), isFalse);

    theme.followShop(shop('dark', toggle: false));
    expect(theme.darkTheme, isTrue, reason: 'the shop leaves no choice');

    theme.followShop(null);
    expect(theme.darkTheme, isFalse,
        reason: 'before the look is known: only the choice');
  });
}
