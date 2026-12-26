import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/shop/screens/shop_screen.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/theme/experience/signature_theme.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/review_and_specification_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/shop_info_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/seller_info_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

import 'a_shop_of_fakes.dart';
import 'app_screen_harness.dart';
import 'theme_v2/worn.dart';

/// Answers a call at once and says nothing of what it holds.
mixin _Empty {
  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.isMethod
      ? Future<ApiResponseModel>.value(ApiResponseModel.withError('nobody'))
      : null;
}

class _Goods extends ChangeNotifier
    with _Empty
    implements SellerProductController {
  @override
  bool get isFilterApply => false;
}

class _Search extends ChangeNotifier
    with _Empty
    implements SearchProductController {}

class _Coupons extends ChangeNotifier with _Empty implements CouponController {}

class _Departments extends ChangeNotifier
    with _Empty
    implements CategoryController {
  @override
  List<CategoryModel> get sellerWiseCategoryList => const [];
}

class _Marks extends ChangeNotifier with _Empty implements BrandController {}

class _Shops extends ChangeNotifier implements ShopController {
  @override
  int get shopMenuIndex => 0;

  @override
  SellerInfoModel? get sellerInfoModel => sellerInfoModelProductDetails;

  @override
  SellerInfoModel? sellerInfoModelProductDetails =
      SellerInfoModel.fromJson(const {
    'seller': {
      'id': 5,
      'total_review': 21,
      'shop': {'id': 5, 'seller_id': 5, 'name': 'One', 'slug': 'one'}
    },
    'avg_rating': '3.095238095238',
    'total_review': 21,
    'total_product': 9
  });

  @override
  Future<void> getSellerInfoProductDetails(String sellerId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.isMethod ? Future<void>.value() : null;
}

class _Config extends ChangeNotifier implements SplashController {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Product extends ChangeNotifier implements ProductDetailsController {
  @override
  ProductDetailsModel? get productDetailsModel =>
      ProductDetailsModel(reviewsCount: 4);

  @override
  bool get isReviewSelected => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Reviews extends ChangeNotifier implements ReviewController {
  _Reviews(this.countedReviews);

  @override
  final int? countedReviews;

  @override
  int get totalReviews => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('a shop’s average has one digit after the point', (tester) async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<ShopController>(create: (_) => _Shops()),
        ChangeNotifierProvider<SplashController>(create: (_) => _Config()),
      ],
      child: wearing(lookOf(), const ShopInfoWidget(sellerId: '1')),
    ));
    expect(find.textContaining('3.1 · 21'), findsOneWidget);
    expect(find.textContaining('3.09'), findsNothing);
  });

  testWidgets(
      'a shop opened by its address tells its average, not its count twice',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            prefs),
        ChangeNotifierProvider<ShopController>(create: (_) => _Shops()),
        ChangeNotifierProvider<SplashController>(create: (_) => _Config()),
        ChangeNotifierProvider<SellerProductController>(
            create: (_) => _Goods()),
        ChangeNotifierProvider<CategoryController>(
            create: (_) => _Departments()),
        ChangeNotifierProvider<BrandController>(create: (_) => _Marks()),
        ChangeNotifierProvider<SearchProductController>(
            create: (_) => _Search()),
        ChangeNotifierProvider<CouponController>(create: (_) => _Coupons()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: signatureTheme(lookOf(), languageCode: 'en'),
        localizationsDelegates: appLocalizations,
        home: const TopSellerProductScreen(
            slug: 'one',
            vacationDurationType: null,
            vacationEndDate: null,
            vacationStartDate: null),
      ),
    ));
    await tester.pump();
    expect(find.text('3.1 · 21 Reviews'), findsOneWidget);
    expect(find.textContaining('21.0'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
      'the tab counts the reviews the line above it does, until the shop answered',
      (tester) async {
    for (final (answered, told) in const [(null, '· 4'), (5, '· 5')]) {
      await tester.pumpWidget(MultiProvider(
        key: UniqueKey(),
        providers: [
          ChangeNotifierProvider<ProductDetailsController>(
              create: (_) => _Product()),
          ChangeNotifierProvider<ReviewController>(
              create: (_) => _Reviews(answered)),
        ],
        child: wearing(lookOf(),
            const ReviewAndSpecificationSectionWidget(averageReview: 3.5)),
      ));
      expect(find.textContaining(told), findsOneWidget);
    }
  });
}
