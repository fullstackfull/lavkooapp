import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/glass_budget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/phone_strength.dart';

import 'worn.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences settings;
  var today = DateTime(2026, 5, 1);
  PhoneStrength phone() => PhoneStrength(settings: settings, now: () => today);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = await SharedPreferences.getInstance();
    today = DateTime(2026, 5, 1);
  });

  test('a phone is strong until something says otherwise', () {
    final one = phone()..hasMemory(5800);
    expect(one.level, Strength.strong);
    expect(one.forPictures, Strength.strong);
    expect(settings.getKeys(), isEmpty);
  });

  test('memory and frames, whichever is less, and the next start knows', () {
    phone().hasMemory(2900);
    expect(phone().level, Strength.middle);

    phone().isTooSlow(greatly: true);
    expect(phone().level, Strength.weak);

    today = today.add(const Duration(days: 20));
    expect(phone().level, Strength.middle,
        reason: 'it was hot perhaps; its memory is what it is');
  });

  test('a slow connection makes pictures smaller and nothing else', () {
    final one = phone();
    for (var answer = 0; answer < 4; answer++) {
      one.wasAnsweredIn(const Duration(seconds: 4));
    }
    expect(one.level, Strength.strong);
    expect(one.forPictures, Strength.middle);

    one.wasAnsweredIn(const Duration(milliseconds: 300));
    expect(one.forPictures, Strength.strong);
  });

  test('frames that are missed take the blur away, also after a new start', () {
    final slow = List.filled(60, const Duration(milliseconds: 40));
    GlassBudget(phone: phone())
      ..judge(slow)
      ..judge(slow);
    expect(phone().level, Strength.weak);
    expect(GlassBudget(phone: phone()).isDeviceWeak, isTrue);
  });

  test('a spared phone lets things come and go, and nothing play by itself',
      () {
    final theme = experienceOf().motion;
    final spared = LavkooMotion.measured(theme, isSpared: true);
    final strong = LavkooMotion.measured(theme);

    expect(strong.allowsAutoplay, isTrue);
    expect(spared.allowsAutoplay, isFalse);
    expect(spared.continuous, isFalse);
    expect(spared.duration, strong.duration);
    expect(spared.distance, strong.distance);
  });

  testWidgets('a picture is decoded no finer than the phone is asked for',
      (tester) async {
    addTearDown(() => PhoneStrength.instance.hasMemory(8000));
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<int?> decoded(int memory) async {
      PhoneStrength.instance.hasMemory(memory);
      await tester.pumpWidget(wearing(
          lookOf(),
          CustomImageWidget(
              key: UniqueKey(), image: 'https://p.test/a.png', width: 100)));
      return tester
          .widget<CachedNetworkImage>(find.byType(CachedNetworkImage))
          .memCacheWidth;
    }

    expect(await decoded(8000), 300);
    expect(await decoded(3000), 200);
    expect(await decoded(1900), 150);
  });
}
