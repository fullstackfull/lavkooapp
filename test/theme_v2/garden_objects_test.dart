import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/before_after.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/scene_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_flash.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// The objects of the house keep what they promise: a ticket is torn where its code begins, a code
/// is copied by a touch, two photographs of one thing are told apart by hand and by ear, a light
/// says what is new, and an object stands where the words are not.
void main() {
  setUpAll(readTheAppsLetters);
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('a ticket', () {
    const box = Rect.fromLTWH(0, 0, 200, 120);
    const lying = TicketOutline(tearAt: .3);
    const standing = TicketOutline(foot: 40);

    test('is torn between its worth and its words, from where the page begins',
        () {
      final (top, foot) = lying.tearIn(box, TextDirection.ltr);
      expect(top.dx, closeTo(60, .1));
      expect(foot.dx, top.dx);
      final (fromRight, _) = lying.tearIn(box, TextDirection.rtl);
      expect(fromRight.dx, closeTo(140, .1));
    });

    test('that stands is torn above its code', () {
      final (start, end) = standing.tearIn(box, TextDirection.ltr);
      expect(start.dy, closeTo(80, .1));
      expect(end.dy, start.dy);
      expect(start.dx, isNot(end.dx));
    });

    test('is bitten where it is torn, and nowhere else', () {
      final path = lying.pathOf(box, TextDirection.ltr);
      expect(path.contains(const Offset(60, 2)), isFalse);
      expect(path.contains(const Offset(60, 118)), isFalse);
      expect(path.contains(const Offset(60, 60)), isTrue);
      expect(path.contains(const Offset(120, 2)), isTrue);
    });
  });

  test('a ribbon ends in a swallow\'s tail on both sides', () {
    const box = Rect.fromLTWH(0, 0, 200, 40);
    final path = const RibbonOutline().pathOf(box, TextDirection.ltr);
    for (final x in [2.0, 198.0]) {
      expect(path.contains(Offset(x, 20)), isFalse);
      expect(path.contains(Offset(x, 2)), isTrue);
    }
    expect(path.contains(const Offset(100, 20)), isTrue);
  });

  group('a code', () {
    testWidgets('is copied by a touch and says so where it was touched',
        (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      var told = 0;
      await tester.pumpWidget(wearing(
          lookOf(),
          Center(
              child: SizedBox(
                  width: 180,
                  child: LavkooCode('TENOFF', onCopied: () => told++))),
          language: 'ar'));
      expect(find.bySemanticsLabel('نسخ TENOFF'), findsOneWidget);
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(LavkooCode)).height,
          greaterThanOrEqualTo(48));

      await tester.tap(find.byType(LavkooCode));
      await tester.pump();
      expect(copied, ['TENOFF']);
      expect(told, 1);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('before and after', () {
    Future<void> shown(WidgetTester tester,
            {String language = 'en', bool isReduced = false}) =>
        tester.pumpWidget(wearing(
            lookOf(),
            const Center(
              child: SizedBox(
                width: 300,
                child: BeforeAfter(
                    before: '', after: '', corners: BorderRadius.zero),
              ),
            ),
            language: language,
            isReduced: isReduced));

    double lineOf(WidgetTester tester) =>
        tester.getCenter(find.byIcon(Icons.compare_arrows_rounded)).dx -
        tester.getTopLeft(find.byType(BeforeAfter)).dx;

    testWidgets('are told apart by ear, a step at a time', (tester) async {
      await shown(tester);
      final heard = tester.getSemantics(find.byType(BeforeAfter));
      expect(heard.label, 'Before, After');
      expect(heard.value, 'Before 50%');
      expect(heard.increasedValue, 'Before 70%');
      expect(heard.decreasedValue, 'Before 30%');
    });

    testWidgets('are drawn aside from where the page begins', (tester) async {
      for (final (language, at) in [('en', 60.0), ('ar', 60.0)]) {
        await shown(tester, language: language);
        expect(lineOf(tester), closeTo(150, .5));
        final corner = tester.getTopLeft(find.byType(BeforeAfter));
        await tester.tapAt(corner + Offset(at, 40));
        await tester.pumpAndSettle();
        expect(lineOf(tester), closeTo(at, .5), reason: language);
        // What was before lies at the start: a fifth of it is left in English, four in Arabic.
        expect(tester.getSemantics(find.byType(BeforeAfter)).value,
            endsWith(language == 'en' ? '20%' : '80%'));
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('stand still at once where nothing may move', (tester) async {
      await shown(tester, isReduced: true);
      await tester.tapAt(
          tester.getTopLeft(find.byType(BeforeAfter)) + const Offset(240, 40));
      await tester.pump();
      expect(lineOf(tester), closeTo(240, .5));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('a light says what is new', () {
    Future<void> shown(WidgetTester tester, String figure,
            {bool isReduced = false}) =>
        tester.pumpWidget(wearing(
            lookOf(),
            Center(
                child: LavkooFlash(
                    of: figure,
                    outline: RoundOutline.all(24),
                    child: Text(figure))),
            isReduced: isReduced));

    testWidgets('once, and not of what is seen for the first time',
        (tester) async {
      await shown(tester, 'SAR 70.00');
      expect(tester.hasRunningAnimations, isFalse);
      await shown(tester, 'SAR 77.00');
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      expect(find.text('SAR 77.00'), findsOneWidget);
      await tester.pump(LavkooFlash.time);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('and never where nothing may move', (tester) async {
      await shown(tester, 'SAR 70.00', isReduced: true);
      await shown(tester, 'SAR 77.00', isReduced: true);
      // The theme of a new app needs its own moment.
      await tester.pump(kThemeAnimationDuration);
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('a clock names its days and keeps its words apart',
      (tester) async {
    for (final (language, words) in [
      ('en', ['days', 'hours', 'minutes', 'seconds']),
      ('ar', ['أيام', 'ساعات', 'دقائق', 'ثوانٍ']),
    ]) {
      await tester.pumpWidget(wearing(
          lookOf(),
          const Center(
            child: ThemeClock(
              left: Duration(days: 18, hours: 5, minutes: 3, seconds: 9),
              label: 'Ends in',
              ink: Color(0xFF123524),
              quiet: Color(0xFF123524),
              size: ThemeClock.small,
            ),
          ),
          language: language));
      for (final figure in ['18', '05', '03', '09']) {
        expect(find.text(figure), findsOneWidget);
      }
      for (var at = 1; at < words.length; at++) {
        expect(
            tester.getRect(find.text(words[at])).left -
                tester.getRect(find.text(words[at - 1])).right,
            greaterThanOrEqualTo(6),
            reason: '$language ${words[at]}');
      }
      expect(find.bySemanticsLabel(RegExp('^Ends in')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('an object stands across from its words, and wears the night',
      (tester) async {
    for (final language in ['en', 'ar']) {
      late Color ink;
      final day = lookOf();
      await tester.pumpWidget(wearing(
          day,
          Center(
            child: SceneStage(
              scene: LavkooScene.van,
              words: (context) {
                ink = LavkooLook.of(context).palette.text;
                return const [Text('Words')];
              },
            ),
          ),
          language: language));
      final object = tester.getCenter(find.byType(LavkooStill)).dx;
      final words = tester.getCenter(find.text('Words')).dx;
      expect(object > words, language == 'en', reason: language);
      expect(ink, day.night.palette.text);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the last row of a pane of figures leaves no hole',
      (tester) async {
    Widget row({required bool isFull}) => wearing(
        lookOf(),
        Center(
          child: SizedBox(
            width: 300,
            child:
                SectionColumns(columns: 2, gap: 20, isFull: isFull, children: [
              for (final name in ['one', 'two', 'three'])
                Container(key: ValueKey(name), height: 20),
            ]),
          ),
        ));

    await tester.pumpWidget(row(isFull: false));
    expect(tester.getSize(find.byKey(const ValueKey('three'))).width, 140);
    await tester.pumpWidget(row(isFull: true));
    expect(tester.getSize(find.byKey(const ValueKey('one'))).width, 140);
    expect(tester.getSize(find.byKey(const ValueKey('three'))).width, 300);
  });

  testWidgets('words of the other language begin where the page begins',
      (tester) async {
    for (final (language, beginning, end) in [
      ('en', TextAlign.left, TextAlign.right),
      ('ar', TextAlign.right, TextAlign.left),
    ]) {
      await tester.pumpWidget(wearing(lookOf(), Builder(builder: (context) {
        expect(beginningOf(context), beginning);
        expect(endOf(context), end);
        return const SizedBox.shrink();
      }), language: language));
    }
  });

  group('the products of a page', () {
    Future<void> shown(WidgetTester tester, Widget list) async =>
        tester.pumpWidget(MultiProvider(
          providers: aShopOfFakes(
              DynamicThemeController(
                  dynamicThemeServiceInterface: FakeThemeService()),
              ThemeEngine.buildRegistry(),
              await SharedPreferences.getInstance()),
          child: wearing(lookOf(), CustomScrollView(slivers: [list]),
              language: 'ar'),
        ));

    testWidgets('keep their room while they are on their way', (tester) async {
      await shown(tester, const LavkooProductList(products: null));
      expect(find.byType(ProductShimmer), findsOneWidget);
      expect(find.byType(LavkooEmpty), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('lead on where there are none', (tester) async {
      await shown(
          tester,
          const LavkooProductList(
              products: [], nothing: 'currently_no_offers_available'));
      expect(find.text('لا توجد عروض حاليًا'), findsOneWidget);
      expect(find.text('تصفح الأقسام'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('the promise of the day a parcel leaves', () {
    Future<void> shown(WidgetTester tester, String cutoff) => draw(
        tester,
        aSection('shipping_cutoff',
            settings: {'cutoff': cutoff, 'subtitle': null}),
        language: 'ar');

    testWidgets('is today until its hour and tomorrow after it',
        (tester) async {
      final now = DateTime.now();
      await shown(tester, '${now.hour}:${now.minute}');
      expect(find.text('ليتم شحن طلبك غدًا'), findsOneWidget);
      if (now.hour < 23) {
        await shown(tester, '23:59');
        expect(find.text('ليتم شحن طلبك غدًا'), findsNothing);
      }
      expect(find.byType(ThemeClock), findsOneWidget);
      await leave(tester);
    });
  });
}
