import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product_details/screens/product_image_screen.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/features/review/domain/models/review_sort.dart';
import 'package:syriapharmacy/features/review/domain/services/review_service_interface.dart';
import 'package:syriapharmacy/features/review/screens/review_screen.dart';
import 'package:syriapharmacy/features/review/widgets/guest_book.dart';
import 'package:syriapharmacy/features/review/widgets/review_section.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

Map<String, dynamic> _aReview(int at, {int photos = 0}) => {
      'id': at,
      'product_id': 7,
      'customer_id': at,
      'comment': at.isEven
          ? 'ملمس خفيف ورائحة هادئة، وصل كما في الصورة $at.'
          : 'It keeps all day and does not dry the lips $at.',
      'rating': 5 - at % 3,
      'created_at': '2026-11-${(28 - at % 27).toString().padLeft(2, '0')}'
          'T10:00:00.000000Z',
      'customer': {'id': at, 'f_name': 'Noura', 'l_name': '$at'},
      'attachment_full_url': [
        for (var photo = 0; photo < photos; photo++)
          {'key': '$photo.webp', 'path': 'https://shop/$photo.webp'}
      ],
    };

/// A shop that hands out [written] reviews ten at a time, or no answer at all.
class _Reviews implements ReviewServiceInterface {
  _Reviews(this.written, {this.answers = true});

  final int written;
  bool answers;
  final List<int> asked = [];
  ReviewSort sortAsked = ReviewSort.newest;

  @override
  Future<dynamic> get(String id,
      {int offset = 1,
      int limit = 10,
      ReviewSort sort = ReviewSort.newest}) async {
    asked.add(offset);
    sortAsked = sort;
    if (!answers) return ApiResponseModel<dynamic>.withError('');
    final first = (offset - 1) * limit;
    return answered({
      'total_size': written,
      'average_rating': '4.25',
      'group-wise-rating': [
        {'rating': 5, 'total': 9},
        {'rating': 4, 'total': 2},
        {'rating': 1, 'total': 1},
      ],
      'reviews': [
        for (var at = first; at < written && at < first + limit; at++)
          _aReview(at, photos: at == 0 ? 2 : 0)
      ],
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<ReviewController> open(WidgetTester tester, Widget page,
      {required _Reviews shop,
      String language = 'en',
      Brightness light = Brightness.light,
      double width = 390,
      double textScale = 1}) async {
    tester.view.physicalSize = Size(width, 780);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
    addTearDown(tester.view.reset);
    final reviews = ReviewController(reviewServiceInterface: shop);
    await reviews.getReviewList(1, productSlug: 'a-lipstick');
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider<ReviewController>.value(value: reviews),
      ],
      child: wearing(lookOf(const {}, light), page,
          language: language, textScale: textScale),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    return reviews;
  }

  for (final (language, light, width, textScale) in const [
    ('en', Brightness.light, 390.0, 1.0),
    ('ar', Brightness.dark, 360.0, 1.3),
    ('ar', Brightness.light, 320.0, 2.0),
  ]) {
    testWidgets(
        'the book is marked with the average and counts each number of stars, '
        '$language, ${light.name}, $width, $textScale', (tester) async {
      await open(tester, const ReviewScreen(),
          shop: _Reviews(12),
          language: language,
          light: light,
          width: width,
          textScale: textScale);

      expect(tester.takeException(), isNull);
      expect(find.text('4.3'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('5: 9\n4: 2\n3: 0\n2: 0\n1: 1')),
          findsOneWidget);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      await leave(tester);
    });
  }

  testWidgets('another order is asked of the shop, from the first part on',
      (tester) async {
    final shop = _Reviews(12);
    final reviews = await open(tester, const ReviewScreen(), shop: shop);
    await tester.tap(find.byType(LavkooChip).at(1));
    await tester.pump(const Duration(milliseconds: 300));

    expect(reviews.sort, ReviewSort.mostStars);
    expect(shop.sortAsked, ReviewSort.mostStars);
    expect(shop.asked.last, 1);
    await leave(tester);
  });

  testWidgets('it goes on with the next part as it is read', (tester) async {
    final shop = _Reviews(12);
    final reviews = await open(tester, const ReviewScreen(), shop: shop);

    for (var pull = 0; pull < 6; pull++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(shop.asked, [1, 2]);
    expect(reviews.reviewList, hasLength(12));
    await leave(tester);
  });

  testWidgets('its photographs are prints that open over the whole screen',
      (tester) async {
    await open(tester, const ReviewScreen(), shop: _Reviews(1));

    expect(find.byType(PrintInABook), findsNWidgets(2));
    await tester.tap(find.byType(PrintInABook).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ProductImageScreen), findsOneWidget);
    await leave(tester);
  });

  testWidgets('reviews that were handed over have no average', (tester) async {
    final shop = _Reviews(0);
    await open(
        tester,
        ReviewScreen(reviewList: [
          for (var at = 0; at < 2; at++) ReviewModel.fromJson(_aReview(at))
        ]),
        shop: shop);

    expect(find.byType(ReviewWidget), findsNWidgets(2));
    expect(find.text('4.3'), findsNothing);
    expect(find.text('2 ratings'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a book nobody wrote in says so', (tester) async {
    await open(tester, const ReviewScreen(), shop: _Reviews(0));

    expect(find.byType(LavkooEmpty), findsOneWidget);
    expect(find.byType(GuestBook), findsNothing);
    await leave(tester);
  });

  testWidgets('a book that did not come can be asked for again',
      (tester) async {
    final shop = _Reviews(3, answers: false);
    await open(tester, const ReviewScreen(), shop: shop);

    expect(find.byType(LavkooAskAgain), findsOneWidget);
    shop.answers = true;
    await tester.tap(find.byType(CustomButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ReviewWidget), findsNWidgets(3));
    await leave(tester);
  });

  testWidgets('the page of a product shows three and leads to all of them',
      (tester) async {
    for (final (written, shown, leadsOn) in const [
      (2, 2, false),
      (3, 3, false),
      (5, 3, true),
    ]) {
      await open(tester, const SingleChildScrollView(child: ReviewSection()),
          shop: _Reviews(written));
      expect(find.byType(ReviewWidget), findsNWidgets(shown));
      expect(find.text(words('en', 'see_more_reviews')),
          leadsOn ? findsOneWidget : findsNothing);
      await leave(tester);
    }
  });
}
