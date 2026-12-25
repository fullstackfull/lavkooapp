import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/filter_parts.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';

class ClearanceProductFilterDialog extends StatefulWidget {
  final String? slug;
  final bool fromShop;
  final List<AuthorModel>? authorList;
  final List<AuthorModel>? publishingHouse;
  final void Function() applyFilter;

  const ClearanceProductFilterDialog(
      {super.key,
      this.slug,
      this.fromShop = true,
      this.authorList,
      this.publishingHouse,
      required this.applyFilter});

  @override
  ClearanceProductFilterDialogState createState() =>
      ClearanceProductFilterDialogState();
}

class ClearanceProductFilterDialogState
    extends State<ClearanceProductFilterDialog> {
  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<SearchProductController>();
    final categoryProvider = context.watch<CategoryController>();
    final brandProvider = context.watch<BrandController>();
    final shopController = context.watch<ShopController>();
    final hasAny = categoryProvider.selectedCategoryIds.isNotEmpty ||
        brandProvider.selectedBrandIds.isNotEmpty ||
        (widget.fromShop
            ? searchProvider.sellerPublishingHouseIds.isNotEmpty ||
                searchProvider.selectedSellerAuthorIds.isNotEmpty
            : searchProvider.publishingHouseIds.isNotEmpty ||
                searchProvider.selectedAuthorIds.isNotEmpty);

    return LavkooSheet(
      title: getTranslated('filter', context) ?? '',
      trailing: hasAny
          ? FilterReset(onTap: () async {
              showDialog(
                  context: context,
                  builder: (ctx) => const CustomLoaderWidget());
              await categoryProvider.resetChecked(
                  widget.fromShop ? widget.slug! : null, widget.fromShop);
              searchProvider.setFilterApply(isFiltered: false);
              categoryProvider.selectedCategoryIds.clear();
              brandProvider.selectedBrandIds.clear();
              searchProvider.selectedSellerAuthorIds.clear();
              searchProvider.sellerPublishingHouseIds.clear();
              searchProvider.publishingHouseIds.clear();
              searchProvider.selectedAuthorIds.clear();
              searchProvider.resetChecked(widget.slug ?? '', widget.fromShop);
              if (context.mounted) {
                Provider.of<SearchProductController>(context, listen: false)
                    .setProductTypeIndex(0, false);
              }
              shopController.disableSearch();

              if (context.mounted) {
                Navigator.of(context).pop();
              }

              if (!widget.fromShop) {
                Provider.of<ProductController>(Get.context!, listen: false)
                    .getClearanceSearchProduct(
                        offset: 1,
                        query: Provider.of<ProductController>(Get.context!,
                                    listen: false)
                                .searchText ??
                            '');
              }
            })
          : null,
      action: CustomButton(
          buttonText: getTranslated('apply', context),
          onTap: widget.applyFilter),
      child: FilterParts(
        fromShop: widget.fromShop,
        categories: categoryProvider.categoryList,
        authors: (widget.fromShop
                ? searchProvider.sellerAuthorsList
                : searchProvider.authorsList) ??
            [],
        publishers: (widget.fromShop
                ? searchProvider.sellerPublishingHouseList
                : searchProvider.publishingHouseList) ??
            [],
      ),
    );
  }
}
