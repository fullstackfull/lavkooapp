import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/lavkoo_hero.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

import 'worn.dart';

/// How tall a hero stands on a phone, and which part of its photo is seen.
void main() {
  ThemeSectionSchema bannerOf(
    String type, {
    Map<String, dynamic> settings = const {},
    Map<String, dynamic> card = const {},
  }) =>
      ThemeSectionSchema.fromJson({
        'uuid': 'a',
        'type': type,
        'settings': {'autoplay': false, ...settings},
        'cards': [
          {
            'image': 'http://127.0.0.1:9/a.png',
            'eyebrow': 'عناية أرقى',
            'title': 'جمال منتقى من علامات كثيرة في مكان واحد',
            'subtitle':
                'مختارات من العناية والجمال، في مكان واحد وبعناية كبيرة',
            'button_text': 'تسوّق الآن',
            ...card,
          }
        ],
      });

  PictureFraming framingOf(
          Map<String, dynamic> section, Map<String, dynamic> card) =>
      PictureFraming.of(bannerOf('hero_banner', settings: section, card: card),
          bannerOf('hero_banner', settings: section, card: card).cards!.single);

  Future<void> show(
    WidgetTester tester,
    ThemeSectionSchema section, {
    LavkooLook? look,
    Size phone = const Size(390, 844),
    double textScale = 1,
    String language = 'ar',
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phone;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wearing(
      look,
      Builder(
        builder: (context) => ThemeStyle(
          fallback: Theme.of(context),
          child: ListView(children: [
            Builder(
                builder: (context) =>
                    const BannerSectionRenderer().build(context, section)!),
          ]),
        ),
      ),
      language: language,
      textScale: textScale,
    ));
    await tester.pump(const Duration(seconds: 1));
  }

  group('a photo is framed', () {
    test('as its card says, then as its section says, then from its middle',
        () {
      expect(framingOf({}, {}), const PictureFraming());
      expect(
        framingOf({'image_fit': 'contain', 'focal_point': '0,100'}, {}),
        const PictureFraming(
            fit: BoxFit.contain, alignment: Alignment.bottomLeft),
      );
      expect(
        framingOf({'image_fit': 'contain', 'focal_point': '0,100'},
            {'image_fit': 'cover', 'focal_point': '75,50'}),
        const PictureFraming(alignment: Alignment(.5, 0)),
      );
      expect(
        framingOf({'image_fit': 'contain', 'focal_point': '100,0'},
            {'image_fit': 'section', 'focal_point': null}),
        const PictureFraming(
            fit: BoxFit.contain, alignment: Alignment.topRight),
      );
    });

    test('and never by what cannot be read', () {
      for (final written in [
        '101,5',
        '5',
        '5,',
        '-1,5',
        '5, 5',
        '1.5,2',
        'left,top',
        '',
        7,
        true,
        [5, 5],
        {'x': 5},
      ]) {
        expect(framingOf({}, {'focal_point': written}), const PictureFraming(),
            reason: '$written');
      }
      expect(framingOf({'image_fit': 'fill'}, {'image_fit': 9}),
          const PictureFraming());
    });

    for (final brightness in Brightness.values) {
      final look = lookOf(const {}, brightness);
      for (final type in const [
        'hero_banner',
        'promotional_banner',
        'split_banner',
        'banner_mosaic',
        'banner_strip',
        'store_banner',
      ]) {
        testWidgets(
            'in a ${brightness.name} $type, '
            'from its own left also where the page is read from the right',
            (tester) async {
          for (final language in ['ar', 'en']) {
            await show(
                tester,
                bannerOf(type,
                    card: {'image_fit': 'contain', 'focal_point': '20,30'}),
                look: look,
                language: language);
            final photo = tester
                .widget<CustomImageWidget>(find.byType(CustomImageWidget));
            expect(photo.fit, BoxFit.contain);
            expect(photo.alignment.x, closeTo(-.6, .001));
            expect(photo.alignment.y, closeTo(-.4, .001));
          }
        });
      }
    }
  });

  group('a hero', () {
    double heightOf(WidgetTester tester) =>
        tester.getSize(find.byType(LavkooHero)).height;

    testWidgets('takes no more of the screen than its look allows',
        (tester) async {
      for (final hero in ['stage', 'immersive']) {
        for (final (most, phone) in [
          (52, const Size(360, 640)),
          (52, const Size(390, 844)),
          (40, const Size(390, 844)),
        ]) {
          await show(tester, bannerOf('hero_banner', settings: {'height': 640}),
              phone: phone,
              look: lookOf({
                'layout': {'hero_height_mobile': most},
                'components': {'hero': hero},
              }));
          expect(heightOf(tester), lessThanOrEqualTo(phone.height * most / 100),
              reason: '$hero $most $phone');
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('that its shop wants lower stays lower', (tester) async {
      await show(tester, bannerOf('hero_banner', settings: {'height': 300}),
          look: lookOf());
      expect(heightOf(tester), 300);
    });

    testWidgets('grows with large words on a small phone, and cuts none',
        (tester) async {
      for (final hero in ['stage', 'immersive']) {
        await show(tester, bannerOf('hero_banner'),
            phone: const Size(320, 480),
            textScale: 1.6,
            look: lookOf({
              'layout': {'hero_height_mobile': 30},
              'components': {'hero': hero},
            }));
        expect(tester.takeException(), isNull);
        final place = tester.getRect(find.byType(LavkooHero));
        for (final words in ['عناية أرقى', 'تسوّق الآن']) {
          final drawn = tester.getRect(find.text(words));
          expect(place.top, lessThan(drawn.top), reason: words);
          expect(place.bottom, greaterThan(drawn.bottom), reason: words);
        }
      }
    });
  });

  testWidgets('a banner alone in its row fills it', (tester) async {
    await show(tester,
        bannerOf('promotional_banner', settings: {'columns': 2, 'gap': 24}));

    expect(tester.getSize(find.byType(PictureTile)).width, greaterThan(340));
  });
}
