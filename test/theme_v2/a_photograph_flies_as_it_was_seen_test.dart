import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';

import 'worn.dart';

/// What flies into the bag is the photograph the shopper looks at, from the first moment, and not an empty disc.
void main() {
  Future<ui.Image> picture(WidgetTester tester) async =>
      (await tester.runAsync(() => createTestImage(width: 40, height: 40)))!;

  testWidgets('a photograph that is seen flies as it is, at once',
      (tester) async {
    final photo = GlobalKey();
    final seen = await picture(tester);
    await tester.pumpWidget(wearing(
      lookOf(const {
        'motion': {'level': 'elegant'}
      }),
      Column(children: [
        SizedBox.square(
            key: photo, dimension: 200, child: RawImage(image: seen)),
        const BasketMark(child: Icon(Icons.shopping_bag)),
      ]),
    ));
    expect(find.byType(RawImage), findsOneWidget);

    flyToBasket(photo, 'https://shop.example.test/photo.png');
    await tester.pump();

    final flying = tester.widget<RawImage>(find.byType(RawImage).last);
    expect(find.byType(RawImage), findsNWidgets(2));
    expect(flying.image!.isCloneOf(seen), isTrue);

    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RawImage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    seen.dispose();
  });

  testWidgets('nothing flies where less movement is asked for', (tester) async {
    final photo = GlobalKey();
    final seen = await picture(tester);
    await tester.pumpWidget(wearing(
      lookOf(),
      Column(children: [
        SizedBox.square(
            key: photo, dimension: 200, child: RawImage(image: seen)),
        const BasketMark(child: Icon(Icons.shopping_bag)),
      ]),
      isReduced: true,
    ));

    flyToBasket(photo, 'https://shop.example.test/photo.png');
    await tester.pump();

    expect(find.byType(RawImage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    seen.dispose();
  });
}
