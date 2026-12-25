import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What this shop sells, as aisles the shopper can walk.
///
/// The store page already loaded the shop's own categories and then showed them
/// in one place only: inside the filter sheet. A shopper had to know that sheet
/// existed to discover what the shop stocks. The rail puts them on the page and
/// runs the same filter the sheet runs — same list, same controller, same
/// request — so the two can never disagree about what a category means here.
class ShopCategoryRail extends StatelessWidget {
  final String slug;

  /// Move the store page to its products tab. The rail narrows the listing;
  /// the page it lives on owns which tab is showing.
  final VoidCallback onBrowse;

  const ShopCategoryRail({
    super.key,
    required this.slug,
    required this.onBrowse,
  });

  Future<void> _apply(BuildContext context, CategoryModel category) async {
    final CategoryController categories =
        Provider.of<CategoryController>(context, listen: false);
    final SellerProductController products =
        Provider.of<SellerProductController>(context, listen: false);

    // Tapping the aisle you are already in is the way back out of it.
    if (category.isSelected ?? false) {
      await categories.resetChecked(slug, true);
      onBrowse();
      return;
    }

    categories.selectOnlyCategoryById(category.id ?? 0);
    onBrowse();
    await products.getSellerProductList(slug, 1, '',
        categoryIds: jsonEncode([category.id]));
    products.setFilterApply(true);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryController>(
        builder: (context, categoryController, _) {
      // THIS shop's categories, never the shared filtered list: that one still
      // holds the marketplace's own categories until the shop's arrive, and a
      // rail drawn from it offered aisles the shop does not stock.
      final List<CategoryModel> categories =
          categoryController.sellerWiseCategoryList;
      if (categories.isEmpty) {
        return const SizedBox.shrink();
      }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooHeading(getTranslated('shop_by_category', context)!),
          // Every aisle is built up front rather than as it comes into view. A shop has a handful of categories, and a lazy horizontal list
          // nested in this page's sliver laid out only its first tile once the tabs had been round-tripped — the rest of the shop simply
          // disappeared.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final category in categories)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: SizedBox(
                    width: 88,
                    child: LavkooTile(
                      name: category.name ?? '',
                      isOn: category.isSelected ?? false,
                      picture: CustomImageWidget(
                          image: category.displayImageUrl ?? '',
                          fit: BoxFit.contain),
                      onTap: () => _apply(context, category),
                    ),
                  ),
                ),
            ]),
          ),
        ]);
      },
    );
  }
}
