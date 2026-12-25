import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/lavkoo_hero.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/controllers/experience_controller.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import 'worn.dart';

/// The look's values change while the app is open: what the customer was doing is not their business, and
/// the values of one storefront are not worn in another.
void main() {
  tearDown(() {
    WornLook.wear(lookOf(), languageCode: 'en');
    StorefrontScope.publish(null);
  });

  GoRouter routerOf(Widget page) => GoRouter(routes: [
        FadeGoRoute(path: '/', builder: (_, __) => page, routes: [
          FadeGoRoute(
              path: 'next',
              builder: (_, __) => const Scaffold(body: Text('next'))),
        ]),
      ]);

  Widget app(GoRouter router, LavkooLook look) {
    WornLook.wear(look, languageCode: 'en');
    return MaterialApp.router(
      routerConfig: router,
      themeAnimationDuration: Duration.zero,
      theme: signatureTheme(look, languageCode: 'en'),
    );
  }

  /// As the app does when the look changes.
  Future<void> drawEverythingAgain(WidgetTester tester) async {
    void draw(Element element) {
      element.markNeedsBuild();
      element.visitChildren(draw);
    }

    draw(tester.element(find.byType(MaterialApp)));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
      'what is typed in an open page stays as the look changes around it',
      (tester) async {
    final router = routerOf(Scaffold(
      body: Column(children: [
        const TextField(),
        const TextField().animateSectionEntrance(),
      ]),
    ));
    await tester.pumpWidget(app(router, lookOf()));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField).first, 'Olaya street');
    await tester.enterText(find.byType(TextField).last, 'gate 4');

    for (final look in [
      lookOf({
        'components': {'mobile_nav': 'docked', 'button': 'outline'},
        'shape': {'radius_card': 4},
      }),
      lookOf(),
      lookOf(const {}, Brightness.dark),
    ]) {
      await tester.pumpWidget(app(router, look));
      await drawEverythingAgain(tester);

      expect(find.text('Olaya street'), findsOneWidget);
      expect(find.text('gate 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a page comes in at the pace of the look', (tester) async {
    Future<double> halfway(LavkooLook look) async {
      final router = routerOf(const Scaffold(body: Text('first')));
      await tester.pumpWidget(app(router, look));
      await tester.pumpAndSettle();
      router.go('/next');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final faded = tester
          .widgetList<FadeTransition>(find.ancestor(
              of: find.text('next'), matching: find.byType(FadeTransition)))
          .map((fade) => fade.opacity.value)
          .fold(1.0, (a, b) => a * b);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      return faded;
    }

    expect(await halfway(lookOf()), lessThan(.9));
    expect(
        await halfway(lookOf({
          'motion': {'level': 'off'}
        })),
        1);
  });

  group('the look on the phone', () {
    late SharedPreferences preferences;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });
    final ivory = experienceOf({
      'shape': {'radius_card': 8}
    });
    final docked = experienceOf({
      'components': {'mobile_nav': 'docked'}
    });
    ExperienceController launch() =>
        ExperienceController(sharedPreferences: preferences);

    test('is the storefront\'s own, though the server does not answer', () {
      StorefrontScope.publish('SA');
      final controller = launch()..take(ivory);

      StorefrontScope.publish('AE');
      controller.wearTheStorefronts();
      expect(controller.experience, Experience.signature);
      controller.take(docked);

      StorefrontScope.publish('SA');
      controller.wearTheStorefronts();
      expect(controller.experience, ivory);
      expect(launch().experience, ivory);
    });

    test('is the published one, though it was first seen as a draft', () {
      launch().take(ivory);
      final controller = launch()..take(docked, isDraft: true);
      expect(launch().experience, ivory);

      controller.take(docked);
      expect(launch().experience, docked);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'an outlined button can be read whatever ground its page asked for, '
        '${brightness.name}', (tester) async {
      final look = lookOf({
        'components': {'button': 'outline'}
      }, brightness);
      for (final asked in [
        look.palette.primary,
        look.palette.mutedText,
        null
      ]) {
        await tester.pumpWidget(wearing(
            look,
            CustomButton(
                buttonText: 'Login', backgroundColor: asked, onTap: () {})));
        final box = tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer).first);
        expect((box.decoration! as BoxDecoration).color!.a, 0);
        expect(tester.widget<Text>(find.text('Login')).style!.color,
            look.palette.primary);
      }
    });
  }

  testWidgets('a section that asks for no glass gives its hero none',
      (tester) async {
    final look = lookOf();
    final own =
        look.copyWith(experience: look.experience.forSection(glass: 'solid'));
    final section = ThemeSectionSchema.fromJson({
      'uuid': 'a',
      'type': 'hero_banner',
      'cards': [
        {'title': 'Curated Beauty'}
      ],
    });
    late BuildContext place;
    await tester.pumpWidget(wearing(
        look,
        Builder(
            // As the page of the theme does it: one style for the page, then each section's own look.
            builder: (context) => ThemeStyle(
                fallback: Theme.of(context),
                child: Theme(
                    data: Theme.of(context).copyWith(extensions: [own]),
                    child: Builder(builder: (context) {
                      place = context;
                      return const SizedBox();
                    }))))));

    final drawn = BannerSectionRenderer().build(place, section)! as dynamic;
    final hero = drawn.child as LavkooHero;
    expect(hero.look.glass.isGlass(GlassPlace.hero), isFalse);
  });
}
