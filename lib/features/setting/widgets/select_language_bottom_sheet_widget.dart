import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/localization/models/language_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class SelectLanguageBottomSheetWidget extends StatefulWidget {
  const SelectLanguageBottomSheetWidget({super.key});

  @override
  State<SelectLanguageBottomSheetWidget> createState() =>
      _SelectLanguageBottomSheetWidgetState();
}

class _SelectLanguageBottomSheetWidgetState
    extends State<SelectLanguageBottomSheetWidget> {
  int selectedIndex = 0;
  @override
  void initState() {
    selectedIndex = Provider.of<LocalizationController>(context, listen: false)
            .languageIndex ??
        0;
    super.initState();
  }

  Future<void> _choose() async {
    final splashController = context.read<SplashController>();
    final productController = context.read<ProductController>();
    final language = AppConstants.languages[selectedIndex];

    await context
        .read<LocalizationController>()
        .setLanguage(Locale(language.languageCode!, language.countryCode));
    if (!mounted) return;
    context.read<CategoryController>().getCategoryList(true);
    productController.getHomeCategoryProductList(true);
    context.read<ShopController>().getTopSellerList(offset: 1);
    context.read<BrandController>().getBrandList(offset: 1);
    productController.getLatestProductList(1);
    productController.getFeaturedProductModel(1, isUpdate: true);
    context.read<FeaturedDealController>().getFeaturedDealList();
    context.read<FlashDealController>().getFlashDealList(true, true);
    productController.getRecommendedProduct();
    productController.getJustForYouProduct(1);
    if (splashController.configModel?.activeTheme == 'theme_fashion') {
      productController.getMostSearchingProduct(1);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('select_language', context),
        action: CustomButton(
            buttonText: '${getTranslated('select', context)}', onTap: _choose),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 22,
            runSpacing: 18,
            children: [
              for (final (index, language) in AppConstants.languages.indexed)
                _LanguageDoor(language,
                    isChosen: index == selectedIndex,
                    onTap: () => setState(() => selectedIndex = index)),
            ],
          ),
        ),
      );
}

/// A language by the first letter it is written with, which its own reader knows before any flag.
class LanguageLetter extends StatelessWidget {
  const LanguageLetter(this.language, {super.key, this.size = 40, this.color});

  final LanguageModel language;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Text(language.languageCode == 'ar' ? 'ع' : 'A',
            textScaler: TextScaler.noScaling,
            style: tajawalBlack.copyWith(
                fontSize: size,
                height: 1.05,
                color: color ?? LavkooLook.of(context).garden.sandText)),
      );
}

class _LanguageDoor extends StatelessWidget {
  const _LanguageDoor(this.language,
      {required this.isChosen, required this.onTap});

  final LanguageModel language;
  final bool isChosen;
  final VoidCallback onTap;

  static const Size _door = Size(128, 158);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!isChosen) LavkooTouch.selection();
          onTap();
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LavkooNiche(
              width: _door.width,
              height: _door.height,
              isChosen: isChosen,
              child: ColoredBox(
                color: look.garden.strongFill,
                child: Center(child: LanguageLetter(language, size: 74)),
              )),
          const SizedBox(height: 12),
          Text(language.languageName!,
              style: (isChosen ? textBold : textMedium)
                  .copyWith(fontSize: 17, color: look.palette.text)),
        ]),
      ),
    );
  }
}
