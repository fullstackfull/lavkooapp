import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_goal.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_refresh.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_fitting_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_page_transition.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';

import '../the_apps_letters.dart';
import 'worn.dart';

/// The parts of the garden at night that every screen is built from keep what they promise: a figure ends on the words it was given, a
/// reader of the screen hears what the eye sees, everything answers to the direction of the page, and nothing is missing where nothing may
/// move.
void main() {
  setUpAll(readTheAppsLetters);

  String written(WidgetTester tester, [Type within = LavkooCount]) {
    final text = tester.widget<Text>(
        find.descendant(of: find.byType(within), matching: find.byType(Text)));
    return text.data ?? text.textSpan!.toPlainText();
  }

  group('a figure', () {
    Widget count(double value, String text, {double? from}) => LavkooCount(
        value: value,
        text: text,
        from: from,
        write: (step) => 'about ${step.toStringAsFixed(1)}');

    testWidgets('ends on exactly the words it was given', (tester) async {
      await tester
          .pumpWidget(wearing(lookOf(), count(228, 'SAR 228.00', from: 0)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(written(tester), startsWith('about '));

      await tester.pump(LavkooCount.time);
      await tester.pump();
      expect(written(tester), 'SAR 228.00');
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('sets out from where it was caught', (tester) async {
      await tester.pumpWidget(wearing(lookOf(), count(100, '100', from: 0)));
      await tester.pump(const Duration(milliseconds: 150));
      final caught = double.parse(written(tester).split(' ').last);
      expect(caught, inExclusiveRange(0, 100));

      await tester.pumpWidget(wearing(lookOf(), count(0, '0')));
      await tester.pump(const Duration(milliseconds: 16));
      final next = double.parse(written(tester).split(' ').last);
      expect(next, closeTo(caught, 12));

      await tester.pump(LavkooCount.time);
      expect(written(tester), '0');
    });

    testWidgets('is there at once where nothing may move', (tester) async {
      await tester.pumpWidget(wearing(
          lookOf(), count(228, 'SAR 228.00', from: 0),
          isReduced: true));
      expect(written(tester), 'SAR 228.00');
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('is heard as it ends, and not on its way', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester
          .pumpWidget(wearing(lookOf(), count(228, 'SAR 228.00', from: 0)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.bySemanticsLabel('SAR 228.00'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('about')), findsNothing);
      semantics.dispose();
    });

    testWidgets('that rolls is one text at rest', (tester) async {
      await tester.pumpWidget(wearing(lookOf(), const LavkooRoll(3)));
      await tester.pumpWidget(wearing(lookOf(), const LavkooRoll(4)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('3'), findsOneWidget, reason: 'it is on its way out');

      await tester.pump(LavkooRoll.time);
      await tester.pump();
      expect(written(tester, LavkooRoll), '4');
    });
  });

  group('an amount', () {
    for (final amount in [
      'SAR 1,234.50',
      '1,234.500 د.ك',
      '-59.30 SAR',
      'SAR 48.48 - SAR 77.53',
      '3 items',
    ]) {
      testWidgets('reads as it was written: $amount', (tester) async {
        await tester.pumpWidget(wearing(lookOf(), LavkooMoney(amount)));
        expect(written(tester, LavkooMoney), amount);
        expect(find.text(amount), findsOneWidget);
      });
    }

    test('has its currency and its fraction apart from its whole', () {
      expect(LavkooMoney.partsOf('SAR 1,234.50'),
          [('SAR ', false), ('1,234', true), ('.50', false)]);
      expect(LavkooMoney.partsOf('551.70 SAR'),
          [('551', true), ('.70', false), (' SAR', false)]);
    });

    test('is told from other words', () {
      for (final amount in ['SAR 72.00', '1,234.500 د.ك', '-15%']) {
        expect(LavkooMoney.isAmount(amount), isTrue, reason: amount);
      }
      for (final other in [
        '2026-12-27',
        'Olaya Street 12, floor 3',
        'Riyadh'
      ]) {
        expect(LavkooMoney.isAmount(other), isFalse, reason: other);
      }
    });

    testWidgets('keeps its small letters large enough to read', (tester) async {
      await tester.pumpWidget(
          wearing(lookOf(), const LavkooMoney('SAR 9.50', size: 14)));
      final text = tester.widget<Text>(find.byType(Text));
      (text.textSpan! as TextSpan).visitChildren((span) {
        expect(span.style?.fontSize ?? 14, greaterThanOrEqualTo(11));
        return true;
      });
    });
  });

  testWidgets('a goal says how far it has come, in the direction of the page',
      (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (language, isAtRight) in [('en', false), ('ar', true)]) {
      await tester.pumpWidget(wearing(
          lookOf(),
          const Center(
              child: SizedBox(
                  width: 300,
                  child: LavkooGoalBar(reached: .25, label: 'delivery'))),
          language: language,
          isReduced: true));

      final bar = tester.getCenter(find.byType(LavkooGoalBar)).dx;
      final knob = tester.getCenter(find.byIcon(Icons.local_shipping_outlined));
      expect(knob.dx > bar, isAtRight, reason: language);
      expect(
          tester.getSemantics(find.bySemanticsLabel('delivery')).value, '25%');
    }
    semantics.dispose();
  });

  test('the corner that is cut out is where the direction of the page ends',
      () {
    const pane = Rect.fromLTWH(0, 0, 300, 200);
    const cut = NotchOutline(radius: 24);
    for (final (direction, open, closed) in [
      (TextDirection.ltr, const Offset(290, 10), const Offset(20, 20)),
      (TextDirection.rtl, const Offset(10, 10), const Offset(280, 20)),
    ]) {
      final path = cut.pathOf(pane, direction);
      expect(path.contains(open), isFalse, reason: '$direction');
      expect(path.contains(closed), isTrue, reason: '$direction');
    }
  });

  testWidgets('a pane is pressed, and a button inside it is its own',
      (tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(wearing(
      lookOf(),
      Center(
        child: LavkooPane(
          onTap: () => pressed.add('pane'),
          child: SizedBox(
            width: 200,
            height: 120,
            child: Align(
              alignment: Alignment.topRight,
              child: LavkooRoundGlass(
                icon: Icons.add,
                label: 'add',
                onTap: () => pressed.add('button'),
              ),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byIcon(Icons.add));
    await tester.tapAt(tester.getCenter(find.byType(LavkooPane)));
    await tester.pumpAndSettle();
    expect(pressed, ['button', 'pane']);
  });

  testWidgets('a pressed thing keeps its size where nothing may move',
      (tester) async {
    await tester.pumpWidget(wearing(
      lookOf(),
      Center(
        child: LavkooPress(
            onTap: () {}, child: const SizedBox(width: 100, height: 60)),
      ),
      isReduced: true,
    ));
    final finger =
        await tester.startGesture(tester.getCenter(find.byType(LavkooPress)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
        tester
            .widget<AnimatedScale>(find.descendant(
                of: find.byType(LavkooPress),
                matching: find.byType(AnimatedScale)))
            .scale,
        1);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('what stands in the night wears it by day too', (tester) async {
    late LavkooLook inside;
    await tester.pumpWidget(wearing(
      lookOf(),
      LavkooNight(child: Builder(builder: (context) {
        inside = LavkooLook.of(context);
        return const SizedBox();
      })),
    ));
    expect(inside.isDark, isTrue);
    expect(inside.palette.background,
        lookOf({}, Brightness.dark).palette.background);
  });

  testWidgets('the rings rest where nothing may move, and say what is awaited',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(wearing(
        lookOf(), const Center(child: LavkooRings(label: 'one moment')),
        isReduced: true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel('one moment'), findsOneWidget);
    semantics.dispose();
  });

  group('the objects of LAVKOO', () {
    testWidgets('are all in the app, and each film has the frames it names',
        (tester) async {
      await tester.pumpWidget(wearing(lookOf(), const SizedBox()));
      final context = tester.element(find.byType(SizedBox).first);
      await tester.runAsync(() async {
        for (final scene in LavkooScene.values) {
          await precacheImage(AssetImage(scene.asset), context,
              onError: (_, __) => fail('${scene.asset} is not there'));
        }
        for (final film in LavkooFilm.values) {
          final strip = await _decoded(film.asset);
          expect(strip.width, film.width * film.frames, reason: film.name);
          expect(strip.height, film.height, reason: film.name);
          strip.dispose();
        }
      });
    });

    testWidgets('a film ends by itself and rests on its last frame',
        (tester) async {
      var isOver = false;
      await tester.pumpWidget(wearing(
          lookOf(),
          Center(
              child: LavkooFilmStrip(LavkooFilm.doorOpen,
                  onEnd: () => isOver = true))));
      await tester.runAsync(() => _decoded(LavkooFilm.doorOpen.asset));
      await tester.pump();
      for (var beat = 0; beat < 40 && !isOver; beat++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(isOver, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('the colours', () {
    for (final brightness in Brightness.values) {
      test('are the garden\'s where the shop chose none, $brightness', () {
        final look = lookOf({}, brightness);
        expect(look.palette.background,
            isNot(look.experience.palette(brightness).background));
        expect(look.garden, same(look.garden));
      });

      test('are the shop\'s where it chose one, $brightness', () {
        final look = lookOf({
          brightness.name: {'primary': '#1E5B4C', 'background': '#102030'},
        }, brightness);
        expect(look.palette.primary, const Color(0xFF1E5B4C));
        expect(look.palette.background, const Color(0xFF102030));
        expect(look.garden.lamp.colors.last, const Color(0xFF1E5B4C));
        expect(look.garden.lightBelow,
            isNot(lookOf({}, brightness).garden.lightBelow));
        expect(look.garden.ground[1], const Color(0xFF102030));
      });

      test('are read on what they stand on, $brightness', () {
        final look = lookOf({}, brightness);
        final garden = look.garden;
        for (final ground in [...garden.ground, look.palette.surface]) {
          for (final (name, ink) in [
            ('ink', look.palette.text),
            ('second', garden.secondInk),
            ('quiet', look.palette.mutedText),
            ('sand', garden.sandText),
          ]) {
            expect(contrastOf(ink, ground), greaterThanOrEqualTo(4.5),
                reason: '$name on $ground');
          }
          for (final (name, mark) in [
            ('sand', garden.sand),
            ('good', garden.good),
            ('back', garden.back),
          ]) {
            expect(contrastOf(mark, ground), greaterThanOrEqualTo(3),
                reason: '$name on $ground');
          }
        }
        for (final light in garden.lamp.colors) {
          expect(contrastOf(garden.lampInk, light), greaterThanOrEqualTo(4.5),
              reason: 'the words of a lit button on $light');
        }
        for (final light in garden.lampCard.colors) {
          expect(
              contrastOf(garden.lampCardInk, light), greaterThanOrEqualTo(4.5),
              reason: 'the words of a lamp card on $light');
        }
      });
    }
  });

  test('a spring begins at rest and ends at rest', () {
    for (final spring in [LavkooSpring.tight, LavkooSpring.soft]) {
      expect(spring.transform(0), 0);
      expect(spring.transform(1), 1);
      expect(spring.transform(.98), closeTo(1, .02));
    }
  });

  group('what follows on a spring', () {
    late double at;
    late double speed;
    Widget following(double to, {bool isReduced = false}) => wearing(
        lookOf(),
        LavkooFollow(
            to: to,
            time: isReduced ? Duration.zero : const Duration(milliseconds: 400),
            builder: (_, place, pace) {
              at = place;
              speed = pace;
              return const SizedBox();
            }));

    testWidgets('goes on from where it was caught, as fast as it was',
        (tester) async {
      await tester.pumpWidget(following(0));
      expect((at, speed), (0, 0));

      await tester.pumpWidget(following(4));
      await tester.pump(const Duration(milliseconds: 90));
      final (caught, pace) = (at, speed);
      expect(caught, inExclusiveRange(0, 4));
      expect(pace, greaterThan(0));

      await tester.pumpWidget(following(0));
      await tester.pump(const Duration(milliseconds: 8));
      expect(at, greaterThan(caught), reason: 'it cannot turn on the spot');
      expect(at, closeTo(caught, .4));

      await tester.pumpAndSettle();
      expect((at, speed), (0, 0));
    });

    testWidgets('is there at once where nothing may move', (tester) async {
      await tester.pumpWidget(following(0, isReduced: true));
      await tester.pumpWidget(following(3, isReduced: true));
      await tester.pump();
      expect((at, speed), (3, 0));
    });
  });

  testWidgets('a page that is pulled down is read again, and then rests',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final answer = Completer<void>();
    var asked = 0;
    await tester.pumpWidget(wearing(
        lookOf(),
        LavkooRefresh(
            from: 100,
            onRefresh: () {
              asked++;
              return answer.future;
            },
            child: ListView(children: const [
              SizedBox(height: 2000, child: Text('page'))
            ]))));
    expect(find.byType(LavkooRings), findsNothing);

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(asked, 1);
    final rings = find.byType(LavkooRings);
    expect(tester.getCenter(rings).dx, 195);
    expect(tester.getTopLeft(rings).dy, greaterThan(100));

    answer.complete();
    await tester.pumpAndSettle();
    expect(rings, findsNothing);
  });

  group('words on a picture', () {
    Widget words(double most, {double width = 300}) => Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            child: LavkooFittingWords(most: most, lines: const [
              FittingLine(
                  importance: 1, child: Text('New', key: ValueKey('new'))),
              FittingLine(
                  importance: 3,
                  child: SizedBox(
                      key: ValueKey('name'),
                      width: 120,
                      height: 40,
                      child: Text('Rose'))),
              FittingLine(
                  importance: 0,
                  above: 4,
                  child: SizedBox(
                      key: ValueKey('more'),
                      width: 260,
                      height: 40,
                      child: Text('For every day'))),
              FittingLine(
                  importance: 2,
                  above: 10,
                  isButton: true,
                  child: SizedBox(
                      key: ValueKey('button'),
                      width: 90,
                      height: 44,
                      child: Text('Look'))),
            ]),
          ),
        );
    Finder of(String key) => find.byKey(ValueKey(key));
    double heightOf(WidgetTester tester) =>
        tester.getSize(find.byType(LavkooFittingWords)).height;

    testWidgets('lose the least important first, and never the last',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wearing(lookOf(), words(400)));
      final all = heightOf(tester);
      expect(tester.getTopLeft(of('button')).dy,
          greaterThan(tester.getBottomLeft(of('more')).dy));

      await tester.pumpWidget(wearing(lookOf(), words(all - 1)));
      expect(of('more').hitTestable(), findsNothing);
      expect(of('button').hitTestable(), findsOneWidget);
      expect(
          tester.getCenter(of('button')).dy,
          moreOrLessEquals(
              tester.getSize(find.byType(LavkooFittingWords)).height / 2,
              epsilon: 1),
          reason: 'it stands beside the words now');
      expect(find.bySemanticsLabel(RegExp('For every day')), findsOneWidget);

      await tester.pumpWidget(wearing(lookOf(), words(10)));
      expect(heightOf(tester), 40);
      expect(of('name').hitTestable(), findsOneWidget);
      expect(of('button').hitTestable(), findsNothing);
      semantics.dispose();
    });

    testWidgets('begin where the page begins', (tester) async {
      for (final (language, isRight) in const [('en', false), ('ar', true)]) {
        await tester
            .pumpWidget(wearing(lookOf(), words(60), language: language));
        final room = tester.getRect(find.byType(LavkooFittingWords));
        final name = tester.getRect(of('name'));
        expect(
            isRight ? name.right : name.left, isRight ? room.right : room.left);
        final button = tester.getRect(of('button'));
        expect(isRight ? button.left : button.right,
            isRight ? room.left : room.right);
      }
    });
  });

  testWidgets('a photograph is seen above its words, however many they are',
      (tester) async {
    for (final (words, height) in [(60.0, 300.0), (400.0, 464.0)]) {
      await tester.pumpWidget(wearing(
          lookOf(),
          Align(
              alignment: Alignment.topCenter,
              child: LavkooEmergingPicture(
                  height: 300,
                  picture: const SizedBox.expand(key: ValueKey('picture')),
                  words:
                      SizedBox(key: const ValueKey('words'), height: words)))));
      final picture = tester.getRect(find.byKey(const ValueKey('picture')));
      final text = tester.getRect(find.byKey(const ValueKey('words')));
      expect(tester.getSize(find.byType(LavkooEmergingPicture)).height, height);
      expect(text.bottom, height);
      expect(text.top - picture.top, greaterThanOrEqualTo(64));
      expect(picture.bottom, lessThan(height), reason: 'the words are read');
    }
  });

  group('on the way from a card to its page', () {
    const outOfTheCard = NicheOutline(foot: 8);
    const onThePage = RoundOutline(BorderRadius.zero);

    Widget photo(PaneOutline outline, Size size) => SizedBox.fromSize(
          size: size,
          child: LavkooWindow(
            outline: outline,
            child: const SharedPhoto(
                tag: 'cream', child: ColoredBox(color: Color(0xFFE8B4B8))),
          ),
        );

    Future<void> open(WidgetTester tester, {bool isReduced = false}) async {
      await tester.pumpWidget(wearing(
          lookOf(),
          Align(
            alignment: Alignment.bottomRight,
            child: photo(outOfTheCard, const Size(64, 80)),
          ),
          isReduced: isReduced));
      unawaited(tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
              builder: (_) => Align(
                  alignment: Alignment.topCenter,
                  child: photo(onThePage, const Size(400, 400))))));
      await tester.pump();
      await tester.pump();
    }

    /// The window the photograph is seen in while it travels.
    Finder travelling() => find.byWidgetPredicate((widget) =>
        widget is ClipRRect && '${widget.clipper}'.contains('OnItsWay'));

    RRect windowOf(WidgetTester tester) => tester
        .widget<ClipRRect>(travelling())
        .clipper!
        .getClip(tester.getSize(travelling()));

    testWidgets('the photograph travels, and its window with it',
        (tester) async {
      await open(tester);
      expect(windowOf(tester).tlRadiusX, closeTo(32, 1));

      await tester.pump(const Duration(milliseconds: 210));
      final half = tester.getSize(travelling());
      expect(half.width, inExclusiveRange(64, 400));
      expect(windowOf(tester).tlRadiusX, inExclusiveRange(0, half.width / 2));

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(travelling(), findsNothing);
    });

    testWidgets('a photograph that others look for goes and comes back whole',
        (tester) async {
      final place = GlobalKey();
      Widget kept(Widget inside) => Center(
            child: SizedBox.square(
                dimension: 80,
                child: SharedPhoto(key: place, tag: 'cream', child: inside)),
          );
      const cream = ColoredBox(color: Color(0xFFE8B4B8));

      await tester.pumpWidget(wearing(lookOf(), kept(cream)));
      final pages = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(pages.push(MaterialPageRoute<void>(
          builder: (_) => photo(onThePage, const Size(400, 400)))));
      await tester.pumpAndSettle();
      pages.pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byKey(place)), const Size.square(80));

      await tester.pumpWidget(wearing(
          lookOf(), kept(KeyedSubtree(key: GlobalKey(), child: cream))));
      expect(tester.takeException(), isAssertionError,
          reason: 'on its way it would stand in two places');
    });

    testWidgets('the light goes out on the one before it comes up on the next',
        (tester) async {
      Finder ground() => find.byType(LavkooGround);

      await open(tester);
      expect(ground(), findsOneWidget);
      double light() => tester
          .widgetList<FadeTransition>(find.ancestor(
              of: find.byType(LavkooWindow).last,
              matching: find.byType(FadeTransition)))
          .first
          .opacity
          .value;

      await tester.pump(const Duration(milliseconds: 100));
      expect(light(), 0, reason: 'the page beneath is still to be seen');
      await tester.pump(const Duration(milliseconds: 200));
      expect(light(), greaterThan(.5));

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(ground(), findsNothing, reason: 'nothing is drawn under a page');
    });

    testWidgets('nothing travels where nothing may move', (tester) async {
      await open(tester, isReduced: true);
      expect(travelling(), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(find.byType(LavkooWindow).last).width, 400);
    });
  });

  testWidgets('a page that is shown again comes up with its light',
      (tester) async {
    Future<void> show(bool isShown, {bool isReduced = false}) =>
        tester.pumpWidget(wearing(lookOf(),
            LavkooComesUp(isShown: isShown, child: const Text('Favourites')),
            isReduced: isReduced));
    double light() => tester
        .widget<FadeTransition>(find
            .descendant(
                of: find.byType(LavkooComesUp),
                matching: find.byType(FadeTransition))
            .last)
        .opacity
        .value;

    await show(true);
    expect(light(), 1, reason: 'the first page is there at once');

    await show(false);
    await show(true);
    expect(light(), 0);
    await tester.pump(const Duration(milliseconds: 60));
    expect(light(), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(light(), 1);

    await show(false, isReduced: true);
    await show(true, isReduced: true);
    await tester.pump(const Duration(milliseconds: 120));
    expect(light(), 1);
  });

  testWidgets('what scrolls away is gone under the header and a pinned row',
      (tester) async {
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      child: wearing(
        lookOf(const {}, Brightness.dark),
        const LavkooPage(title: 'Categories', hasBack: false, slivers: [
          LavkooPinned(child: SizedBox.expand()),
          SliverToBoxAdapter(
              child: ColoredBox(
                  color: Color(0xFFFF0000),
                  child: SizedBox(height: 2000, width: double.infinity))),
        ]),
      ),
    ));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();

    final red = await _pixels(tester);
    int redAt(double y) => red.getUint8((y.toInt() * 390 + 8) * 4);
    for (var y = 0.0; y < 119; y++) {
      expect(redAt(y), lessThan(80), reason: 'at $y');
    }
    expect(redAt(200), 255);
  });

  testWidgets('the ground lies under a page and takes no touch from it',
      (tester) async {
    var touched = false;
    await tester.pumpWidget(wearing(
        lookOf(),
        LavkooGround(
            child: Center(
                child: TextButton(
                    onPressed: () => touched = true,
                    child: const Text('here'))))));
    await tester.tap(find.text('here'));
    expect(touched, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the ground goes on under the phone's own bar without a seam",
      (tester) async {
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<Uint8List> phone({required double bar}) async {
      tester.view.padding = FakeViewPadding(bottom: bar);
      await tester.pumpWidget(RepaintBoundary(
        child: wearing(
          lookOf(),
          const LavkooSafeGround(
              child: LavkooGround(child: SizedBox.expand(key: Key('page')))),
        ),
      ));
      expect(tester.getSize(find.byKey(const Key('page'))).height, 700 - bar);
      return (await _pixels(tester)).buffer.asUint8List();
    }

    final whole = await phone(bar: 0);
    final withBar = await phone(bar: 34);
    var furthest = 0;
    for (var at = 0; at < whole.length; at++) {
      furthest = math.max(furthest, (whole[at] - withBar[at]).abs());
    }
    expect(furthest, lessThan(4), reason: 'the grain of a gradient is 2');
  });

  testWidgets('a sheet goes on in its own colour under the phone\'s own bar',
      (tester) async {
    const sheet = Color(0xFF123456);
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
      child: wearing(
        lookOf(),
        LavkooSafeGround(
          child: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
                pageBuilder: (_, __, ___) =>
                    const LavkooGround(child: SizedBox.expand())),
          ),
        ),
      ),
    ));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    Future<Color> foot() async {
      final at = ((700 - 10) * 390 + 195) * 4;
      final pixels = await _pixels(tester);
      return Color.fromARGB(pixels.getUint8(at + 3), pixels.getUint8(at),
          pixels.getUint8(at + 1), pixels.getUint8(at + 2));
    }

    final ground = await foot();
    expect(ground, isNot(sheet));

    navigator.push(PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, __, ___) =>
            const LavkooToTheEdge(color: sheet, child: SizedBox.expand())));
    await tester.pumpAndSettle();
    expect(await foot(), sheet);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(await foot(), ground);
  });

  testWidgets(
      'the dimming behind a question goes on under the phone\'s own bar',
      (tester) async {
    const night = Color(0xFF102030);
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    Route<void> page(Widget child) =>
        PageRouteBuilder<void>(pageBuilder: (_, __, ___) => child);
    await tester.pumpWidget(RepaintBoundary(
      child: wearing(
        lookOf(),
        LavkooSafeGround(
          child: Navigator(
            observers: [LavkooOpenPages()],
            onGenerateRoute: (_) => page(
                const LavkooToTheEdge(color: night, child: SizedBox.expand())),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    Future<Color> foot() async {
      final at = ((700 - 10) * 390 + 195) * 4;
      final pixels = await _pixels(tester);
      return Color.fromARGB(pixels.getUint8(at + 3), pixels.getUint8(at),
          pixels.getUint8(at + 1), pixels.getUint8(at + 2));
    }

    expect(await foot(), night);

    navigator.push(RawDialogRoute<void>(
        barrierColor: const Color(0x80000000),
        pageBuilder: (_, __, ___) => const SizedBox.shrink()));
    await tester.pumpAndSettle();
    final dimmed = await foot();
    expect(dimmed.computeLuminance(), lessThan(night.computeLuminance()));

    navigator.push(page(const LavkooGround(child: SizedBox.expand())));
    await tester.pumpAndSettle();
    expect(await foot(), isNot(anyOf(night, dimmed)),
        reason: 'another page hides the question with its dimming');

    navigator.pop();
    await tester.pumpAndSettle();
    expect(await foot(), dimmed);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(await foot(), night);
  });
}

/// What the outermost [RepaintBoundary] shows, one pixel to each point.
Future<ByteData> _pixels(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final drawn = await tester
          .renderObject<RenderRepaintBoundary>(
              find.byType(RepaintBoundary).first)
          .toImage();
      final bytes = (await drawn.toByteData())!;
      drawn.dispose();
      return bytes;
    }))!;

Future<({int width, int height, VoidCallback dispose})> _decoded(
    String asset) async {
  final strip = await decodeImageFromList(
      (await rootBundle.load(asset)).buffer.asUint8List());
  return (width: strip.width, height: strip.height, dispose: strip.dispose);
}
