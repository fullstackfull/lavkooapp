import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';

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
        .languageIndex ?? 0;
    super.initState();
  }

  Future<void> _choose() async {
    final splashController = context.read<SplashController>();
    final productController = context.read<ProductController>();

                    await Provider.of<LocalizationController>(context, listen: false)
                        .setLanguage(Locale(
                            AppConstants.languages[selectedIndex].languageCode!,
                            AppConstants.languages[selectedIndex].countryCode));
                    Provider.of<CategoryController>(context, listen: false)
                        .getCategoryList(true);
                    productController.getHomeCategoryProductList(true);
                    Provider.of<ShopController>(context, listen: false)
                        .getTopSellerList(offset: 1);
                    Provider.of<BrandController>(context, listen: false)
                        .getBrandList(offset: 1);
                    productController.getLatestProductList(1);
                    productController.getFeaturedProductModel(1,
                        isUpdate: true);
                    Provider.of<FeaturedDealController>(context, listen: false)
                        .getFeaturedDealList();
                    Provider.of<FlashDealController>(context, listen: false)
                        .getFlashDealList(true, true);
                    productController.getRecommendedProduct();
                    productController.getJustForYouProduct(1);

                    if (splashController.configModel?.activeTheme ==
                        "theme_fashion") {
                      productController.getMostSearchingProduct(1);
                    }

                    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return LavkooSheet(
      title: getTranslated('select_language', context),
      note: getTranslated('choose_your_language_to_proceed', context),
      action: CustomButton(
          buttonText: '${getTranslated('select', context)}', onTap: _choose),
      child: Column(children: [
        for (final (index, language) in AppConstants.languages.indexed)
          LavkooChoice(
            title: language.languageName!,
            leading: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(language.imageUrl!, width: 30)),
            isChosen: index == selectedIndex,
            onTap: () => setState(() => selectedIndex = index),
          ),
      ]),
    );
  }
}
