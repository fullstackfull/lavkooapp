import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

/// What the lists of the whole shop can be narrowed by.
NarrowingOffer whatTheShopOffers(BuildContext context) {
  final config = context.watch<SplashController>().configModel;
  final names = context.watch<SearchProductController>();

  return NarrowingOffer(
    hasKinds: config?.digitalProductSetting == '1',
    lowest: config?.productMinUnitPriceRange,
    highest: config?.productMaxUnitPriceRange,
    categories: context.watch<CategoryController>().departments,
    brands: context.watch<BrandController>().brandList,
    authors: names.authorsList ?? const [],
    houses: names.publishingHouseList ?? const [],
  );
}

/// What the list of one seller can be narrowed by. The server neither orders it nor looks at its prices.
NarrowingOffer whatASellerOffers(BuildContext context) {
  final names = context.watch<SearchProductController>();

  return NarrowingOffer(
    hasOrder: false,
    hasPrices: false,
    hasKinds:
        context.watch<SplashController>().configModel?.digitalProductSetting ==
            '1',
    categories: context.watch<CategoryController>().sellerWiseCategoryList,
    brands: context.watch<BrandController>().sellerWiseBrandModel?.brands ??
        const [],
    authors: names.sellerAuthorsList ?? const [],
    houses: names.sellerPublishingHouseList ?? const [],
  );
}
