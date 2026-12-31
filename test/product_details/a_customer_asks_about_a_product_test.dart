import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:syriapharmacy/features/product_details/widgets/asked_about_it.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../the_apps_letters.dart';
import '../theme_v2/what_is_drawn.dart';
import '../theme_v2/worn.dart';

class _Shop extends Fake implements ProductDetailsServiceInterface {
  final pages = <int>[];
  final asked = <String>[];
  String? refuses;

  @override
  Future<ApiResponseModel> getQuestions(int productId, int page) async {
    pages.add(page);

    return answered({
      'total_size': 2,
      'beware': 'Not medical advice',
      'questions': [
        {
          'id': page,
          'question': 'Question $page?',
          'answer': 'Answer $page',
          'answered_by': 'The shop',
          'answered_at': '2026-12-01T10:00:00+00:00',
        }
      ],
    });
  }

  @override
  Future<ApiResponseModel> ask(int productId, String question) async {
    asked.add(question);

    return refuses == null
        ? answered({'message': 'Sent'})
        : ApiResponseModel.withError(refuses);
  }
}

void main() {
  setUpAll(readTheAppsLetters);
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  late _Shop shop;

  Future<void> open(WidgetTester tester, Widget page,
      {bool isOffered = true, String language = 'en'}) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shop = _Shop();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ...aShopOfFakes(
            DynamicThemeController(
                dynamicThemeServiceInterface: FakeThemeService()),
            ThemeEngine.buildRegistry(),
            await SharedPreferences.getInstance()),
        ChangeNotifierProvider<SplashController>(
            create: (_) => SplashWithConfig(
                ConfigModel()..features = {'product_questions': isOffered})),
        ChangeNotifierProvider(
            create: (_) =>
                ProductDetailsController(productDetailsServiceInterface: shop)),
      ],
      child: wearing(lookOf(), page, language: language),
    ));
    await tester.pumpAndSettle();
  }

  const list = SingleChildScrollView(child: AskedAboutIt(product: 7));

  for (final language in ['en', 'ar']) {
    testWidgets('what was answered is read a page at a time, $language',
        (tester) async {
      await open(tester, list, language: language);
      expect(find.text('Answer 1'), findsOneWidget);
      expect(find.text('Not medical advice'), findsOneWidget);
      expect(find.text('Answer 2'), findsNothing);

      await tester.tap(find.text(words(language, 'see_more')));
      await tester.pumpAndSettle();
      expect(find.text('Answer 2'), findsOneWidget);
      expect(find.text(words(language, 'see_more')), findsNothing);
      expect(shop.pages, [1, 2]);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  testWidgets('a shop that takes no questions is not asked for them',
      (tester) async {
    await open(tester, list, isOffered: false);
    expect(shop.pages, isEmpty);
    expect(find.text(words('en', 'ask_about_this_product')), findsNothing);
    await leave(tester);
  });

  testWidgets('a question of nothing is not sent, and a refusal is said',
      (tester) async {
    await open(tester, const AskSheet(product: 7));
    expect(tester.takeException(), isNull);
    shop.refuses = 'Not now';
    await tester.tap(find.text(words('en', 'send')));
    await tester.pumpAndSettle();
    expect(shop.asked, isEmpty);

    await tester.enterText(find.byType(TextField), ' Is it for dry skin? ');
    await tester.tap(find.text(words('en', 'send')));
    await tester.pumpAndSettle();
    expect(shop.asked, ['Is it for dry skin?']);
    expect(find.textContaining('Not now'), findsOneWidget);
    await leave(tester);
  });
}
