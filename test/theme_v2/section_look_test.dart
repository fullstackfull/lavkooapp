import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';

import 'worn.dart';

/// One section may be drawn a little differently from the look it stands in.
void main() {
  test('it chooses its glass and the shape of its photos', () {
    final look = experienceOf();
    final own = look.forSection(glass: 'solid', imageRatio: 'tall');

    expect(own.glass.isGlass(GlassPlace.hero), isFalse);
    expect(own.glass.isGlass(GlassPlace.header), isTrue);
    expect(own.layout.imageAspect, lessThan(look.layout.imageAspect));
    expect(own.light.primary, look.light.primary);
  });

  test('what follows the theme, or is unknown, is the look\'s', () {
    final look = experienceOf();
    for (final asked in [null, 'theme', 'crystal', '']) {
      expect(look.forSection(glass: asked, imageRatio: asked), same(look));
      expect(Entrance.of(asked), Entrance.rise);
    }
  });

  testWidgets('it comes in the way it asks, and with "none" is simply there',
      (tester) async {
    Future<(double, double)> atFirst(Entrance entrance,
        {bool isReduced = false}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(wearing(
          lookOf(),
          LavkooReveal.asked(
              arrival: Arrival(entrance: entrance),
              child: const SizedBox(height: 90, width: 90, child: Text('x'))),
          isReduced: isReduced));
      await tester.pump(const Duration(milliseconds: 1));
      final opacity = tester
          .widget<Opacity>(
              find.ancestor(of: find.text('x'), matching: find.byType(Opacity)))
          .opacity;
      final box = tester.getRect(find.text('x'));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getRect(find.text('x')).size.width,
          greaterThanOrEqualTo(box.width));
      return (opacity, box.top);
    }

    expect((await atFirst(Entrance.none)).$1, 1);
    expect((await atFirst(Entrance.fade)).$1, lessThan(.2));
    expect((await atFirst(Entrance.fade)).$2, 0);
    expect((await atFirst(Entrance.rise)).$2, greaterThan(5));
    expect((await atFirst(Entrance.rise, isReduced: true)).$2, 0);
  });

  testWidgets('a grid laid out whole in the page appears as the page scrolls',
      (tester) async {
    await tester.pumpWidget(wearing(
      lookOf(),
      ListView(children: [
        Column(children: [
          const SizedBox(height: 1500),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              LavkooReveal(child: RepaintBoundary(child: Text('x'))),
            ],
          ),
        ]),
      ]),
    ));
    double opacity() => tester
        .widget<Opacity>(
            find.ancestor(of: find.text('x'), matching: find.byType(Opacity)))
        .opacity;

    await tester.pump(const Duration(seconds: 1));
    expect(opacity(), 0);

    await tester.drag(find.byType(ListView), const Offset(0, -1300));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(), 1);
  });
}
