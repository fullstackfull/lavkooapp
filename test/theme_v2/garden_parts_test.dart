import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_stepper.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/banner_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

import '../the_apps_letters.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// The parts that things are sold with keep what they promise: a name is read whole and in its own direction, prices are the words that
/// were given, a count is changed only where it may be, and what is on its way rests where nothing may move.
void main() {
  setUpAll(readTheAppsLetters);

  const style = TextStyle(fontSize: 16, height: 1.3);

  Future<RenderParagraph> named(WidgetTester tester, String name, double width,
      {String language = 'ar'}) async {
    await tester.pumpWidget(wearing(
        lookOf(),
        Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
                width: width,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [LavkooName(name, style: style)]))),
        language: language));
    return tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(name), matching: find.byType(RichText)));
  }

  List<double> widthsOf(RenderParagraph name) {
    final text = TextPainter(
        text: name.text,
        textDirection: name.textDirection,
        maxLines: name.maxLines)
      ..layout(maxWidth: name.size.width);
    return [for (final line in text.computeLineMetrics()) line.width];
  }

  group('a name', () {
    for (final name in [
      'كريم مرطب للوجه من الورد الطائفي 2',
      'سيروم للوجه الصبار من إلفين 2',
      'Rose Oud Eau de Parfum 100',
    ]) {
      testWidgets('leaves no number alone on its last line: $name',
          (tester) async {
        await named(tester, name, 700);
        final whole = tester.getSize(find.text(name)).width;

        // Wide enough for all of it but the number, or for a little less.
        for (final missing in [2.0, 6.0, 12.0]) {
          final lines = widthsOf(await named(tester, name, whole - missing));
          expect(lines, hasLength(2));
          expect(lines.last, greaterThan(lines.first * .5), reason: '$missing');
        }
        expect(find.text(name), findsOneWidget);
      });
    }

    testWidgets('is read in its own direction and begins where the page does',
        (tester) async {
      final latin = await named(tester, 'Rose Oud Eau de Parfum', 300);
      expect(latin.textDirection, TextDirection.ltr);
      expect(tester.getTopRight(find.byType(LavkooName)).dx, 800);

      final arabic =
          await named(tester, 'عطر الورد والعود', 300, language: 'en');
      expect(arabic.textDirection, TextDirection.rtl);
      expect(tester.getTopLeft(find.byType(LavkooName)).dx, 0);
    });

    testWidgets('leaves none alone where its room is given, and keeps its side',
        (tester) async {
      const name = 'ماء عطر الفانيلا من إيريزيه لين 1999';
      await named(tester, name, 700);
      final whole = tester.getSize(find.text(name)).width;

      for (final (language, isCentred) in const [
        ('ar', false),
        ('en', false),
        ('ar', true),
      ]) {
        await tester.pumpWidget(wearing(
            lookOf(const {}),
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                  width: whole - 6,
                  child: LavkooName(name, style: style, isCentred: isCentred)),
            ),
            language: language));
        final lines = widthsOf(tester.renderObject<RenderParagraph>(find
            .descendant(of: find.text(name), matching: find.byType(RichText))));
        expect(lines, hasLength(2));
        expect(lines.last, greaterThan(lines.first * .5));

        final room = tester.getRect(find.byType(LavkooName));
        final text = tester.getRect(find.text(name));
        expect(room.width, whole - 6);
        expect(
            switch ((language, isCentred)) {
              (_, true) => text.center.dx - room.center.dx,
              ('ar', _) => text.right - room.right,
              _ => text.left - room.left,
            },
            closeTo(0, .5),
            reason: '$language, $isCentred');
      }
    });

    testWidgets('is written a little smaller before it is cut', (tester) async {
      const name = 'Rose water gentle cleansing foam 58';
      final whole = await named(tester, name, 2000);
      final room = whole.size.width * .5;
      final words = await named(tester, name, room);

      expect(words.didExceedMaxLines, isFalse);
      expect(tester.getRect(find.byType(LavkooName)).width, room);
      expect(tester.getRect(find.text(name)).width, lessThanOrEqualTo(room));
    });

    testWidgets('has all of its room where it is longer than its lines',
        (tester) async {
      const name = 'كريم مرطب للوجه من الورد الطائفي وماء الورد والعسل الجبلي';
      final long = await named(tester, name, 120);
      expect(long.didExceedMaxLines, isTrue);
      expect(tester.getSize(find.byType(LavkooName)).width, 120);
    });
  });

  for (final kind in ['signature', 'minimal', 'framed']) {
    testWidgets(
        'a $kind card has room for a name and prices in letters of two scripts',
        (tester) async {
      final look = lookOf({
        'components': {'product_card': kind}
      });
      for (final scale in [1.0, 1.4]) {
        await tester.pumpWidget(wearing(
            look,
            Builder(
                builder: (context) => Center(
                    child: SizedBox(
                        width: 172,
                        height: LavkooProductCard.heightOf(context, look, 172),
                        child: LavkooProductCard(
                            look: look,
                            heroTag: '$scale',
                            photoKey: GlobalKey(),
                            photo: '',
                            name: 'ماء عطر الصبار من فيرنويل 527',
                            meta: 'فيرنويل Paris',
                            rating: const ('4.0', '12'),
                            price: 'SAR 218.88',
                            oldPrice: 'SAR 257.50',
                            heart: const SizedBox.square(dimension: 44),
                            onTap: () {})))),
            language: 'ar',
            textScale: scale));
        expect(tester.takeException(), isNull, reason: '$scale');
      }
    });
  }

  test('a name is written without its maker where that is told beside it', () {
    for (final (name, maker, written) in [
      ('Cedarline Aloe cream 1', 'Cedarline', 'Aloe cream 1'),
      ('cedarline moisturising cream', 'Cedarline', 'Moisturising cream'),
      ('كريم مرطب الصبار من سيدرلاين 1', 'سيدرلاين', 'كريم مرطب الصبار 1'),
      ('لوشن بعد الشمس من سحلب', 'سحلب', 'لوشن بعد الشمس'),
      // The maker is all there is, or is only a part of another word.
      ('Cedarline 1', 'Cedarline', 'Cedarline 1'),
      ('Cedarlines cream', 'Cedarline', 'Cedarlines cream'),
      ('كريم من سحلبية', 'سحلب', 'كريم من سحلبية'),
      ('Serum', '', 'Serum'),
    ]) {
      expect(withoutMaker(name, maker), written);
    }
  });

  testWidgets('a price tells what it is, what it was and what is taken off',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(),
        LavkooPrice('SAR 72.00',
            former: 'SAR 96.00', saving: LavkooSaving.written(25))));

    for (final words in ['SAR 72.00', 'SAR 96.00', '−25%']) {
      expect(find.text(words), findsOneWidget, reason: words);
    }
  });

  testWidgets(
      'prices beside each other are on one line, whether something is taken off, whether it can be ordered or not',
      (tester) async {
    const button = SizedBox.square(key: ValueKey('button'), dimension: 48);
    Widget price(String written, {String? former, Widget button = button}) =>
        Expanded(
            child: Column(children: [
          const Spacer(),
          LavkooPrice(written,
              former: former,
              saving: former == null ? null : LavkooSaving.written(25),
              hasFormerAbove: true,
              button: button),
        ]));
    await tester.pumpWidget(wearing(
        lookOf(),
        Center(
            child: SizedBox(
                width: 600,
                height: 120,
                child: Row(children: [
                  price('SAR 72.00', former: 'SAR 96.00'),
                  price('SAR 48.25'),
                  price('SAR 33.10',
                      button: const SizedBox.square(dimension: 48)),
                ])))));

    double lineOf(String words) => tester.getCenter(find.text(words)).dy;
    expect(lineOf('SAR 48.25'), lineOf('SAR 72.00'));
    expect(lineOf('SAR 33.10'), lineOf('SAR 72.00'));
    expect(lineOf('SAR 96.00'), lessThan(lineOf('SAR 72.00')));
    final buttons = find.byKey(const ValueKey('button'));
    expect(tester.getCenter(buttons.at(0)).dy, lineOf('SAR 72.00'));
    expect(tester.getCenter(buttons.at(1)).dy, lineOf('SAR 72.00'));
  });

  testWidgets('a count waits for the shop\'s answer', (tester) async {
    final steps = <String>[];
    Widget stepper({required int quantity, required bool isBusy}) => wearing(
        lookOf(),
        Center(
            child: SizedBox(
                width: 160,
                child: LavkooStepper(
                    look: lookOf(),
                    quantity: quantity,
                    isRemoving: quantity == 1,
                    isBusy: isBusy,
                    onLess: () => steps.add('less'),
                    onMore: () => steps.add('more')))));

    await tester.pumpWidget(stepper(quantity: 1, isBusy: false));
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpWidget(stepper(quantity: 1, isBusy: true));
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(steps, ['more']);
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(stepper(quantity: 2, isBusy: false));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove_rounded));
    expect(steps, ['more', 'less']);
  });

  testWidgets('an arch is as high as it says under any of its names',
      (tester) async {
    const names = ['عطور', 'العناية بالبشرة والجسم'];
    for (final scale in [1.0, 1.6]) {
      late double height;
      await tester.pumpWidget(wearing(lookOf(), Builder(builder: (context) {
        height = LavkooArch.heightOf(context, 96, names: names);
        return Align(
            alignment: Alignment.topCenter,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final name in names)
                LavkooArch(name: name, picture: null, onTap: () {}),
            ]));
      }), language: 'ar', textScale: scale));
      final highest = names
          .map((name) => tester
              .getSize(find.ancestor(
                  of: find.text(name), matching: find.byType(LavkooArch)))
              .height)
          .reduce((one, other) => one > other ? one : other);
      expect(highest, closeTo(height, .5), reason: '$scale');
    }
  });

  group('what is on its way', () {
    testWidgets('is heard of once and not read bone by bone', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wearing(
          lookOf(),
          const LavkooBones(
              child: Column(children: [
            LavkooBones(child: LavkooBone(width: 90, height: 90)),
            LavkooBone(width: 90, height: 12),
          ]))));
      final said = MaterialLocalizations.of(
              tester.element(find.byType(LavkooBones).first))
          .refreshIndicatorSemanticLabel;
      expect(find.bySemanticsLabel(said), findsOneWidget);
      semantics.dispose();
    });

    for (final (reason, groups, isReduced) in [
      ('the phone', <String, dynamic>{}, true),
      (
        'the theme',
        <String, dynamic>{
          'components': {'loading': 'none'}
        },
        false
      ),
    ]) {
      testWidgets('rests where $reason asks for it', (tester) async {
        await tester.pumpWidget(wearing(lookOf(groups),
            const LavkooBones(child: LavkooBone(width: 90, height: 90)),
            isReduced: isReduced));
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);
      });
    }
  });

  testWidgets(
      'a finger that swipes a row finds things there and not on their way',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(),
        SizedBox(
            height: 200,
            child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemExtent: 300,
                itemCount: 12,
                itemBuilder: (_, index) =>
                    LavkooReveal(child: Text('part $index'))))));
    await tester.pumpAndSettle();

    final finger = await tester.startGesture(const Offset(700, 100));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pump();
    await finger.moveBy(const Offset(-560, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    for (final part in find.textContaining('part').evaluate()) {
      final fades = <Animation<double>>[];
      part.visitAncestorElements((element) {
        if (element.widget case final FadeTransition fade) {
          fades.add(fade.opacity);
        }
        return element.widget is! LavkooReveal;
      });
      expect(fades.every((fade) => fade.value == 1), isTrue,
          reason: (part.widget as Text).data);
    }
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a banner without a picture shows the category it leads to',
      (tester) async {
    PicturesOnTheirWay.install();
    final categories = CategoryController(categoryServiceInterface: null)
      ..categoryList.add(CategoryModel(
          id: 3,
          imageFullUrl: ImageFullUrl(
              key: '', path: 'https://shop.test/skin.png', status: 200)));
    Future<void> stage(ThemeAction leadsTo) =>
        tester.pumpWidget(ChangeNotifierProvider.value(
            value: categories,
            child: wearing(
                lookOf(),
                SizedBox(
                    width: 360,
                    height: 240,
                    child: BannerStage(leadsTo: leadsTo, seed: 1)))));

    await stage(const ThemeAction(type: 'category', id: 3));
    expect(
        tester.widget<CustomImageWidget>(find.byType(CustomImageWidget)).image,
        'https://shop.test/skin.png');
    expect(find.byType(LavkooStill), findsNothing);

    for (final elsewhere in const [
      ThemeAction(type: 'category', id: 4),
      ThemeAction(type: 'product', id: 3),
      ThemeAction.none,
    ]) {
      await stage(elsewhere);
      expect(find.byType(CustomImageWidget), findsNothing);
      expect(find.byType(LavkooStill), findsOneWidget);
    }
  });

  group('the names of several shelves', () {
    const names = [
      'وصل حديثًا',
      'الأعلى تقييمًا',
      'Best sellers',
      'مختارات المتجر'
    ];
    final light = find.byWidgetPredicate((widget) =>
        widget is PositionedDirectional &&
        widget.top == 0 &&
        widget.bottom == 0);

    /// Draws the first one open and gives back what opens another, with nothing else on the page
    /// drawn anew.
    Future<ValueNotifier<int>> draw(WidgetTester tester,
        {ValueChanged<int>? onSelect, bool isReduced = false}) async {
      final open = ValueNotifier(0);
      addTearDown(open.dispose);
      await tester.pumpWidget(wearing(
          lookOf(),
          Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                  width: 300,
                  child: ValueListenableBuilder(
                    valueListenable: open,
                    builder: (context, index, _) => LavkooTabs(
                        labels: names,
                        index: index,
                        onSelect: onSelect ?? (_) {}),
                  ))),
          isReduced: isReduced));
      return open;
    }

    testWidgets('are told apart by a light that travels to the open one',
        (tester) async {
      final hearing = tester.ensureSemantics();
      final asked = <int>[];
      final open = await draw(tester, onSelect: asked.add);
      expect(tester.getSemantics(find.text(names[0])),
          isSemantics(isSelected: true, isButton: true));
      expect(tester.getSemantics(find.text(names[1])),
          isSemantics(isSelected: false, isButton: true));
      expect(tester.getCenter(light).dx,
          closeTo(tester.getCenter(find.text(names[0])).dx, 1));

      await tester.tap(find.text(names[1]));
      expect(asked, [1]);

      final before = tester.getCenter(light).dx;
      open.value = 1;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final after = tester.getCenter(find.text(names[1])).dx;
      expect(
          tester.getCenter(light).dx,
          inExclusiveRange(after < before ? after : before,
              after < before ? before : after));

      await tester.pumpAndSettle();
      expect(tester.getCenter(light).dx,
          closeTo(tester.getCenter(find.text(names[1])).dx, 1));
      hearing.dispose();
    });

    testWidgets(
        'come into sight when they are opened, at once where less may move',
        (tester) async {
      final open = await draw(tester, isReduced: true);
      final room = tester.getRect(find.byType(LavkooTabs));
      expect(room.contains(tester.getCenter(find.text(names.last))), isFalse);

      open.value = names.length - 1;
      await tester.pump();
      await tester.pump();
      expect(room.contains(tester.getCenter(find.text(names.last))), isTrue);
      expect(tester.getCenter(light).dx,
          closeTo(tester.getCenter(find.text(names.last)).dx, 1));

      // The ink of the names fades over in 120 ms, and then nothing moves.
      await tester.pump(const Duration(milliseconds: 121));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  test('no letters are smaller than an eye reads without effort', () {
    // Fourteen is for what is read, thirteen for labels, twelve for the count on an icon and the axis of a chart.
    const least = 13.0;
    const countedOnAnIcon = {'lib/common/page/lavkoo_figures.dart'};
    final written = RegExp(r'fontSize:\s*(\d+(?:\.\d+)?)\b(?!\s*[*/])');
    final small = <String>[
      for (final folder in [
        'lib/theme',
        'lib/common/page',
        'lib/features/dashboard',
        'lib/features/home',
        'lib/features/dynamic_theme',
      ])
        for (final file in Directory(folder).listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            for (final match in written.allMatches(file.readAsStringSync()))
              if (double.parse(match.group(1)!) <
                  (countedOnAnIcon.contains(file.path) ? 12 : least))
                '${file.path}: ${match.group(0)}',
    ];
    expect(small, isEmpty);
  });
}
