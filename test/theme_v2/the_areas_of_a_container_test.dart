import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/container_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/icon_and_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

import '../the_apps_letters.dart';
import 'a_film_that_plays.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

typedef Thing = (String, Map<String, dynamic>);

const Map<String, dynamic> _toAProduct = {
  'type': 'product',
  'id': 3,
  'slug': 'serum',
};

Thing area([Map<String, dynamic> settings = const {}]) => ('area', settings);
Thing words(String title, [String content = '']) =>
    ('text', {'title': title, 'content': content});
Thing line(String title, [String subtitle = '']) => (
      'usp',
      {'title': title, 'subtitle': subtitle, 'icon': 'secure'},
    );
Thing button(String title, [String style = 'primary']) =>
    ('button', {'title': title, 'style': style, 'action': _toAProduct});
Thing picture([String caption = '']) => (
      'picture',
      {'image': 'https://pictures.test/shelf.png', 'title': caption},
    );

/// A container with [things] in it, one after the other as the server sends them.
Map<String, dynamic> holding(List<Thing> things,
        [Map<String, dynamic> settings = const {}]) =>
    {
      'uuid': 'areas',
      'id': 1,
      'type': 'container',
      'variant': settings['style'] ?? 'plain',
      'settings': {'title': 'The areas', ...settings},
      'blocks': [
        for (final (index, (kind, own)) in things.indexed)
          {'id': index, 'type': kind, 'settings': own},
      ],
      'source': const {'kind': 'inline'},
    };

const Size _phone = Size(390, 844);
const Size _tablet = Size(820, 1180);
const Size _wide = Size(1194, 834);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AFilmThatPlays.install();
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  /// The area [words] stand in.
  Rect areaOf(WidgetTester tester, String words) =>
      tester.getRect(_areaOf(words));

  group('what stands in an area', () {
    testWidgets('is what follows it, until the next one', (tester) async {
      await draw(
          tester,
          holding([
            words('Before any area'),
            area(),
            words('Skin care', 'Three steps'),
            line('Morning', 'Wash'),
            line('Evening'),
            button('Begin'),
            button('Ask us', 'outline'),
            area(),
            picture('On the shelf'),
          ]),
          screen: _wide);

      for (final (own, others) in const [
        ('Before any area', ['Skin care', 'On the shelf']),
        ('Skin care', ['Before any area', 'On the shelf']),
        ('On the shelf', ['Before any area', 'Skin care']),
      ]) {
        for (final other in others) {
          expect(find.descendant(of: _areaOf(own), matching: find.text(other)),
              findsNothing);
        }
      }
      for (final inIt in ['Three steps', 'Morning', 'Wash', 'Evening']) {
        expect(
            find.descendant(
                of: _areaOf('Skin care'), matching: find.text(inIt)),
            findsOneWidget);
      }
      final begin = tester.getRect(find.widgetWithText(LavkooButton, 'Begin'));
      final ask = tester.getRect(find.widgetWithText(LavkooButton, 'Ask us'));
      expect(ask.top, begin.top, reason: 'buttons that follow are one row');
      expect(ask.left - begin.right, closeTo(10, .01));
      expect(find.byType(ThemePicture), findsOneWidget);
      await leave(tester);
    });

    testWidgets('fills no more than four of them', (tester) async {
      await draw(
          tester,
          holding([
            for (var at = 1; at <= 5; at++) ...[area(), words('Area $at')],
          ]),
          screen: _wide);

      expect(areaOf(tester, 'Area 5'), areaOf(tester, 'Area 4'));
      await leave(tester);
    });

    testWidgets('and an area with nothing in it is not drawn', (tester) async {
      await draw(
          tester,
          holding([
            area({'background': '#053522', 'padding': 40}),
            ('text', const {'title': '', 'content': null}),
            ('button', const {'title': 'Leads nowhere'}),
            area(),
            words('Alone'),
          ]),
          screen: _wide);

      expect(find.text('Leads nowhere'), findsNothing);
      expect(areaOf(tester, 'Alone').width, greaterThan(1100));
      await leave(tester);

      for (final things in <List<Thing>>[
        [],
        [area(), area()],
        [
          area(),
          ('text', const {}),
          ('spacer', const {'title': 'x'})
        ],
      ]) {
        expect(
            const ContainerSectionRenderer()
                .canRender(ThemeSectionSchema.fromJson(holding(things))),
            isFalse,
            reason: '$things');
      }
    });
  });

  group('the areas', () {
    List<Thing> three([int share = 1]) => [
          area({'share': share}),
          words('One'),
          area(),
          words('Two'),
          area(),
          words('Three'),
        ];

    testWidgets('have their share of a wide page', (tester) async {
      await draw(tester, holding(three(2)), screen: _wide);

      expect(areaOf(tester, 'One').width,
          closeTo(areaOf(tester, 'Two').width * 2, .5));
      expect(areaOf(tester, 'Three').top, areaOf(tester, 'One').top);

      await draw(
          tester,
          holding([
            area(const {'share': 3}),
            words('One'),
            area(),
            words('Two'),
          ]),
          screen: _tablet);
      expect(areaOf(tester, 'One').width,
          closeTo(areaOf(tester, 'Two').width * 3, .5));
      await leave(tester);
    });

    testWidgets('stand two and two on a tablet, as wide as one another',
        (tester) async {
      await draw(tester, holding(three(2)), screen: _tablet);

      expect(areaOf(tester, 'One').width, areaOf(tester, 'Two').width);
      expect(
          areaOf(tester, 'Three').top, greaterThan(areaOf(tester, 'One').top));
      expect(areaOf(tester, 'Three').left, areaOf(tester, 'One').left);
      await leave(tester);
    });

    testWidgets('stand under one another on a phone, or two by two',
        (tester) async {
      await draw(tester, holding(three(2), const {'gap': 32}), screen: _phone);
      expect(areaOf(tester, 'One').left, areaOf(tester, 'Two').left);
      expect(areaOf(tester, 'Two').top - areaOf(tester, 'One').bottom, 32);

      for (final language in const ['en', 'ar']) {
        await draw(
            tester, holding(three(2), const {'on_a_phone': 'two', 'gap': 12}),
            screen: _phone, language: language);
        final (one, two) = (areaOf(tester, 'One'), areaOf(tester, 'Two'));
        expect(one.top, two.top);
        expect(one.width, two.width);
        expect(language == 'ar' ? one.left - two.right : two.left - one.right,
            closeTo(12, .01));
      }

      await draw(tester, holding(three(), const {'on_a_phone': 'two'}),
          screen: _phone, textScale: 2);
      expect(areaOf(tester, 'One').left, areaOf(tester, 'Two').left,
          reason: 'large letters have a row of their own');
      await leave(tester);
    });

    testWidgets('are as high as the highest, with what they hold in its place',
        (tester) async {
      final tops = <String, double>{};
      for (final vertical in const ['top', 'middle', 'bottom']) {
        await draw(
            tester,
            holding([
              area({'vertical': vertical}),
              words('Short'),
              area(),
              words('Long', 'A line\n' * 9),
            ]),
            screen: _tablet);
        expect(areaOf(tester, 'Short').height, areaOf(tester, 'Long').height);
        tops[vertical] = tester.getTopLeft(find.text('Short')).dy;
      }

      expect(tops['middle'], greaterThan(tops['top']! + 40));
      expect(tops['bottom'], greaterThan(tops['middle']! + 40));
      await leave(tester);
    });

    testWidgets('stand at their own side, or at that of the section',
        (tester) async {
      TextAlign sideOf(String words) =>
          tester.widget<Text>(find.text(words)).textAlign!;

      await draw(
          tester,
          holding([
            area(const {'alignment': 'section'}),
            words('As the section'),
            area(const {'alignment': 'start'}),
            words('At the start'),
            button('Begin'),
            area(const {'alignment': 'end'}),
            words('At the end'),
          ], const {
            'alignment': 'center',
          }),
          screen: _wide);

      expect(sideOf('As the section'), TextAlign.center);
      expect(sideOf('At the start'), TextAlign.left);
      expect(sideOf('At the end'), TextAlign.right);
      expect(tester.getRect(find.widgetWithText(LavkooButton, 'Begin')).left,
          areaOf(tester, 'At the start').left);
      await leave(tester);
    });
  });

  group('the ground of an area', () {
    testWidgets('has letters, signs and buttons that are read on it',
        (tester) async {
      for (final brightness in Brightness.values) {
        for (final shape in const ['solid', 'outline']) {
          for (final (colour, ground) in const [
            ('#F3D9DC', Color(0xFFF3D9DC)),
            ('#053522', Color(0xFF053522)),
          ]) {
            await draw(
                tester,
                holding([
                  area({'background': colour, 'padding': 24}),
                  words('Skin care', 'Three steps'),
                  line('Morning', 'Wash'),
                  button('Begin'),
                  button('Ask us', 'outline'),
                  button('Later', 'quiet'),
                ]),
                look: lookOf({
                  'components': {'button': shape},
                }, brightness));

            final filled = shape == 'solid';
            for (final said in const [
              'Skin care', 'Three steps', 'Morning', 'Wash', 'Begin', //
              'Ask us', 'Later',
            ]) {
              final ink = tester.widget<Text>(find.text(said)).style!.color!;
              final behind = said == 'Begin' && filled
                  ? tester
                      .widget<LavkooButton>(
                          find.widgetWithText(LavkooButton, said))
                      .color!
                  : ground;
              expect(contrastOf(ink, behind), greaterThanOrEqualTo(4.5),
                  reason: '$said on $colour, $brightness, $shape');
            }
            final outlined = tester.widget<LavkooButton>(
                find.widgetWithText(LavkooButton, 'Ask us'));
            expect(contrastOf(outlined.borderColor!, ground),
                greaterThanOrEqualTo(3));
            final sign = tester.widget<Icon>(find.descendant(
                of: find.byType(IconAndWords), matching: find.byType(Icon)));
            expect(contrastOf(sign.color!, ground), greaterThanOrEqualTo(3));
          }
        }
      }
      await leave(tester);
    });

    testWidgets('is a card where that was asked for, but for one with a colour',
        (tester) async {
      Future<(double, double, Decoration?)> drawnAs(
          String style, Map<String, dynamic> own) async {
        await draw(
            tester, holding([area(own), words('In it')], {'style': style}),
            screen: _phone);
        final around = areaOf(tester, 'In it');
        final inside = tester.getRect(find.text('In it'));
        return (
          inside.left - around.left,
          inside.top - around.top,
          tester.widget<Container>(_areaOf('In it')).decoration,
        );
      }

      expect(await drawnAs('plain', const {}), (0.0, 0.0, null));
      expect(await drawnAs('plain', const {'padding': 32}), (32.0, 32.0, null));

      final (left, top, card) = await drawnAs('card', const {'padding': 8});
      // The edge of a pane is light on it, and takes no place of its own.
      expect((left, top), (20.0, 20.0));
      expect(card, isA<PaneDecoration>());
      expect((await drawnAs('card', const {'padding': 40})).$1, 40);

      final (air, _, colour) =
          await drawnAs('card', const {'background': '#F3D9DC'});
      expect(air, 0);
      expect((colour! as BoxDecoration).color, const Color(0xFFF3D9DC));
      await leave(tester);
    });
  });

  testWidgets('nothing runs out of the smallest phone, or is cut in it',
      (tester) async {
    const long = 'A rather long word like incomprehensibilities';
    final things = <Thing>[
      for (var at = 0; at < 4; at++) ...[
        area(
            {'padding': 64, 'share': 3, if (at.isOdd) 'background': '#053522'}),
        words('$long $at', 'What is written under it goes on and on.'),
        picture('A caption that goes on $at'),
        line('$long, line $at', 'With more words under it'),
        button('Take me to all the products $at'),
        button('Or read the guide first $at', 'outline'),
      ],
    ];
    for (final brightness in Brightness.values) {
      for (final (language, letters) in const [
        ('ar', 1.0),
        ('ar', 2.0),
        ('en', 1.0),
        ('en', 2.0),
      ]) {
        for (final style in const ['plain', 'card']) {
          for (final onAPhone in const ['stack', 'two']) {
            await draw(
                tester,
                holding(things,
                    {'style': style, 'on_a_phone': onAPhone, 'gap': 40}),
                look: lookOf(const {}, brightness),
                screen: const Size(320, 700),
                language: language,
                textScale: letters);
            expect(tester.takeException(), isNull,
                reason: '$language, $brightness, $letters, $style, $onAPhone');
            for (final text in tester.widgetList<Text>(find.descendant(
                of: find.byKey(theSection), matching: find.byType(Text)))) {
              if (text.data!.startsWith(long)) {
                expect(text.maxLines, isNull);
                expect(text.overflow, isNull);
              }
            }
          }
        }
      }
    }
    await leave(tester);
  });
}

/// Of what is drawn around the words of an area, its own ground is the nearest.
Finder _areaOf(String words) =>
    find.ancestor(of: find.text(words), matching: find.byType(Container)).first;
