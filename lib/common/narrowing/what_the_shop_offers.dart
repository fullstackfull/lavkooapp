import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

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
    authors: _toChooseFrom(context, names.authorsList),
    houses: _toChooseFrom(context, names.publishingHouseList),
  );
}

/// The same for a list whose own products are asked what it can be narrowed by further.
NarrowingOffer whatThisListOffers(BuildContext context) =>
    whatTheShopOffers(context)
        .asking(context.watch<SearchProductController>().further);

/// Asks the shop what its products for [words] can be narrowed by further, where it wants that to be asked.
void askWhatNarrows(BuildContext context,
    {String words = '',
    Narrowing narrowing = const Narrowing(),
    String? offer}) {
  final isAsked =
      context.read<SplashController>().configModel?.offers('more_filters') ??
          false;
  if (!isAsked) return;
  context
      .read<SearchProductController>()
      .askWhatNarrows(query: words, narrowing: narrowing, offer: offer);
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
    authors: _toChooseFrom(context, names.sellerAuthorsList),
    houses: _toChooseFrom(context, names.sellerPublishingHouseList),
  );
}

/// The server counts the works that name nobody as those of one it calls "Unknown", under the number nought. Alone it is nothing to
/// choose.
List<AuthorModel> _toChooseFrom(
    BuildContext context, List<AuthorModel>? names) {
  if (names == null || names.every((one) => one.id == 0)) return const [];

  return [
    for (final one in names)
      if (one.id == 0)
        AuthorModel(id: 0, name: getTranslated('unknown', context))
      else
        one,
  ];
}
