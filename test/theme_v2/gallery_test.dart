import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';

import 'worn.dart';

void main() {
  testWidgets(
      'the photo that travelled here stands until the first of the page is loaded',
      (tester) async {
    final look = lookOf();
    await tester.pumpWidget(wearing(
      look,
      SingleChildScrollView(
          child: LavkooGallery(
        look: look,
        heroTag: 'a',
        arrivedAs: 'https://example.test/small.png',
        photos: const [
          'https://example.test/1.png',
          'https://example.test/2.png',
        ],
      )),
    ));

    final first = tester
        .widgetList<CustomImageWidget>(find.byType(CustomImageWidget))
        .firstWhere((photo) => photo.image.endsWith('/1.png'));
    expect((first.meanwhile! as CustomImageWidget).image,
        'https://example.test/small.png');
  });
}
