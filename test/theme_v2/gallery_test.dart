import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

import 'worn.dart';

Widget _page(List<String> photos) {
  final look = lookOf();
  return wearing(
    look,
    SingleChildScrollView(
        child: LavkooGallery(
      look: look,
      heroTag: 'a',
      arrivedAs: 'https://example.test/small.png',
      photos: photos,
    )),
  );
}

void main() {
  CachedNetworkImage small(WidgetTester tester) => tester
      .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
      .firstWhere((photo) => photo.imageUrl.endsWith('/small.png'));

  testWidgets(
      'the photo that travelled here moves over for the others, and is not decoded again',
      (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final niche = find.byType(LavkooWindow).first;
    await tester.pumpWidget(_page(const ['https://example.test/small.png']));
    final alone = tester.getSize(niche);
    final decoded = small(tester).memCacheWidth;

    await tester.pumpWidget(_page(const [
      'https://example.test/1.png',
      'https://example.test/2.png',
    ]));
    expect(tester.getSize(niche), alone, reason: 'it does not jump');
    expect(small(tester).memCacheWidth, decoded);

    await tester.pump(const Duration(milliseconds: 100));
    final underWay = tester.getSize(niche).width;
    await tester.pump(const Duration(seconds: 2));
    final among = tester.getSize(niche).width;
    expect(underWay, allOf(lessThan(alone.width), greaterThan(among)));
    expect(small(tester).memCacheWidth, decoded);
  });

  testWidgets(
      'the photo that travelled here stands until the first of the page is loaded',
      (tester) async {
    await tester.pumpWidget(_page(const [
      'https://example.test/1.png',
      'https://example.test/2.png',
    ]));

    final first = tester
        .widgetList<CustomImageWidget>(find.byType(CustomImageWidget))
        .firstWhere((photo) => photo.image.endsWith('/1.png'));
    expect((first.meanwhile! as CustomImageWidget).image,
        'https://example.test/small.png');

    final drawn = tester
        .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
        .firstWhere((photo) => photo.imageUrl.endsWith('/1.png'));
    expect(drawn.fadeInDuration, Duration.zero,
        reason: 'the ground does not shine through while they change');
    expect(drawn.fadeOutDuration, greaterThan(Duration.zero));
  });
}
