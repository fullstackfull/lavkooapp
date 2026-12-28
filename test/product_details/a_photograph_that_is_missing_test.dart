import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_view/photo_view.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/product_details/screens/product_image_screen.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

import '../theme_v2/worn.dart';

void main() {
  testWidgets('where a photograph is missing stands an empty stage',
      (tester) async {
    await tester.pumpWidget(wearing(
      lookOf(const {}, Brightness.light),
      ProductImageScreen(
          title: 'A cream',
          initial: 0,
          imageList: [ImageFullUrl(path: ''), ImageFullUrl(path: null)]),
      language: 'en',
    ));
    await tester.pumpAndSettle();

    final page = find.byType(PhotoView);
    expect(page, findsOneWidget);
    expect(find.descendant(of: page, matching: find.byType(LavkooStageLight)),
        findsOneWidget);
    expect(
        find.descendant(of: page, matching: find.byType(Image)), findsNothing,
        reason: 'no picture of a picture');

    // The next one is reached by its niche.
    await tester.tap(find.byType(CustomImageWidget).last);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
