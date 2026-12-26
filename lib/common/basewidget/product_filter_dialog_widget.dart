import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/filter_parts.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ProductFilterDialog extends StatefulWidget {
  final String? slug;
  final bool fromShop;
  const ProductFilterDialog({super.key, this.slug, this.fromShop = true});

  @override
  ProductFilterDialogState createState() => ProductFilterDialogState();
}

class ProductFilterDialogState extends State<ProductFilterDialog> {
  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<SearchProductController>();
    final categoryProvider = context.watch<CategoryController>();
    final brandProvider = context.watch<BrandController>();
    final productController = context.watch<SellerProductController>();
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
                                          builder: (ctx) =>
                                              const CustomLoaderWidget());

                                      await categoryProvider.resetChecked(
                                          widget.fromShop ? widget.slug! : null,
                                          widget.fromShop);
                                      searchProvider.setFilterApply(
                                          isFiltered: false);
                                      categoryProvider.selectedCategoryIds
                                          .clear();
                                      brandProvider.selectedBrandIds.clear();
                                      searchProvider.selectedSellerAuthorIds
                                          .clear();
                                      searchProvider.sellerPublishingHouseIds
                                          .clear();
                                      searchProvider.publishingHouseIds.clear();
                                      searchProvider.selectedAuthorIds.clear();
                                      searchProvider.resetChecked(
                                          widget.slug, widget.fromShop);

                                      if (context.mounted) {
                                        Provider.of<SearchProductController>(
                                                context,
                                                listen: false)
                                            .setProductTypeIndex(0, false);

                                        if (widget.fromShop) {
                                          await Provider.of<
                                                      SellerProductController>(
                                                  context,
                                                  listen: false)
                                              .getSellerProductList(
                                            widget.slug.toString(),
                                            1,
                                            "",
                                            categoryIds: '[]',
                                            brandIds: '[]',
                                            authorIds: '[]',
                                            publishingIds: '[]',
                                            productType: 'all',
                                          );
                                        } else {
                                          await searchProvider.searchProduct(
                                            query: searchProvider
                                                .searchController.text,
                                            offset: 1,
                                            brandIds: '[]',
                                            categoryIds: '[]',
                                            authorIds: '[]',
                                            publishingIds: '[]',
                                            sort: searchProvider.sortText,
                                            priceMin: '',
                                            priceMax: '',
                                          );
                                        }

                                        if (context.mounted) {
                                          Navigator.of(context).pop();
                                          Navigator.of(context).pop();
                                        }
                                      }
                                    })
          : null,
      action: CustomButton(
          buttonText: getTranslated('apply', context),
          onTap: brandProvider.selectedBrandIds.isEmpty &&
                                categoryProvider.selectedCategoryIds.isEmpty &&
                                (widget.fromShop
                                    ? searchProvider
                                            .selectedSellerAuthorIds.isEmpty &&
                                        searchProvider
                                            .sellerPublishingHouseIds.isEmpty
                                    : searchProvider
                                            .selectedAuthorIds.isEmpty &&
                                        searchProvider
                                            .publishingHouseIds.isEmpty) &&
                                (searchProvider.productTypeIndex != 0 &&
                                    searchProvider.productTypeIndex != 1 &&
                                    searchProvider.productTypeIndex != 2)
                            ? null
                            : () {
                                searchProvider.setFilterApply(isFiltered: true);
                                List<int> selectedBrandIdsList = [];
                                List<int> selectedCategoryIdsList = [];

                                for (CategoryModel category
                                    in categoryProvider.filteredCategoryList) {
                                  if (category.isSelected!) {
                                    selectedCategoryIdsList.add(category.id!);
                                  }
                                }

                                for (CategoryModel category
                                    in categoryProvider.filteredCategoryList) {
                                  if (category.isSelected!) {
                                    if (category.subCategories != null) {
                                      for (int i = 0;
                                          i < category.subCategories!.length;
                                          i++) {
                                        if (category
                                                .subCategories?[i].isSelected ??
                                            false) {
                                          selectedCategoryIdsList.add(
                                              category.subCategories![i].id!);
                                        }
                                      }
                                    }
                                  }
                                }
                                for (BrandModel brand
                                    in brandProvider.brandList) {
                                  if (brand.checked!) {
                                    selectedBrandIdsList.add(brand.id!);
                                  }
                                }

                                if (searchProvider.productTypeIndex == 1 &&
                                    selectedCategoryIdsList.isEmpty &&
                                    selectedBrandIdsList.isEmpty &&
                                    searchProvider.productTypeIndex == 0) {
                                  showCustomSnackBarWidget(
                                      getTranslated(
                                          'select_brand_or_category_first',
                                          context),
                                      context,
                                      snackBarType: SnackBarType.warning);
                                } else if (searchProvider.productTypeIndex ==
                                        2 &&
                                    ((searchProvider
                                                .selectedAuthorIds.isEmpty &&
                                            searchProvider
                                                .publishingHouseIds.isEmpty) ||
                                        (searchProvider.selectedSellerAuthorIds
                                                .isEmpty &&
                                            searchProvider
                                                .sellerPublishingHouseIds
                                                .isEmpty)) &&
                                    searchProvider.productTypeIndex == 0) {
                                  showCustomSnackBarWidget(
                                      getTranslated(
                                          'select_author_or_publishing_first',
                                          context),
                                      context,
                                      snackBarType: SnackBarType.warning);
                                } else {
                                  String selectedCategoryId =
                                      selectedCategoryIdsList.isNotEmpty
                                          ? jsonEncode(selectedCategoryIdsList)
                                          : '[]';
                                  String selectedBrandId =
                                      selectedBrandIdsList.isNotEmpty
                                          ? jsonEncode(selectedBrandIdsList)
                                          : '[]';
                                  String selectedAuthorId = widget.fromShop
                                      ? searchProvider.selectedSellerAuthorIds
                                              .isNotEmpty
                                          ? jsonEncode(searchProvider
                                              .selectedSellerAuthorIds)
                                          : '[]'
                                      : searchProvider
                                              .selectedAuthorIds.isNotEmpty
                                          ? jsonEncode(
                                              searchProvider.selectedAuthorIds)
                                          : '[]';
                                  String selectedPublishingId = widget.fromShop
                                      ? searchProvider.sellerPublishingHouseIds
                                              .isNotEmpty
                                          ? jsonEncode(searchProvider
                                              .sellerPublishingHouseIds)
                                          : '[]'
                                      : searchProvider
                                              .publishingHouseIds.isNotEmpty
                                          ? jsonEncode(
                                              searchProvider.publishingHouseIds)
                                          : '[]';

                                  if (widget.fromShop) {
                                    productController
                                        .getSellerProductList(
                                            widget.slug.toString(), 1, "",
                                            categoryIds: selectedCategoryId,
                                            brandIds: selectedBrandId,
                                            authorIds: selectedAuthorId,
                                            publishingIds: selectedPublishingId,
                                            productType: searchProvider
                                                        .productTypeIndex ==
                                                    0
                                                ? 'all'
                                                : searchProvider
                                                            .productTypeIndex ==
                                                        1
                                                    ? 'physical'
                                                    : 'digital')
                                        .then((value) {
                                      if (value.response?.statusCode == 200) {
                                        if (context.mounted) {
                                          Provider.of<SellerProductController>(
                                                  context,
                                                  listen: false)
                                              .setFilterApply(true);
                                          Navigator.pop(context);
                                        }
                                      }
                                    });
                                  } else {
                                    searchProvider.searchProduct(
                                        query: searchProvider
                                            .searchController.text
                                            .toString(),
                                        offset: 1,
                                        brandIds: selectedBrandId,
                                        categoryIds: selectedCategoryId,
                                        authorIds: selectedAuthorId,
                                        publishingIds: selectedPublishingId,
                                        sort: searchProvider.sortText,
                                        priceMin: searchProvider
                                            .minPriceForFilter
                                            .toString(),
                                        priceMax: searchProvider
                                            .maxPriceForFilter
                                            .toString());
                                    Navigator.pop(context);
                                  }
                                }
                              }),
      child: FilterParts(
        fromShop: widget.fromShop,
        categories: categoryProvider.filteredCategoryList,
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
