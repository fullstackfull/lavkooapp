import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/clearance_sale_filter_dialog_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class ClearanceSaleAllProductScreen extends StatefulWidget {
  const ClearanceSaleAllProductScreen({super.key});

  @override
  State<ClearanceSaleAllProductScreen> createState() =>
      _ClearanceSaleAllProductScreenState();
}

class _ClearanceSaleAllProductScreenState
    extends State<ClearanceSaleAllProductScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final categoryController =
      Provider.of<CategoryController>(Get.context!, listen: false);
  final brandController =
      Provider.of<BrandController>(Get.context!, listen: false);

  @override
  void initState() {
    super.initState();
    Provider.of<ProductController>(Get.context!, listen: false)
        .disableSearch(isUpdate: false);
    Provider.of<ProductController>(Get.context!, listen: false)
        .getClearanceSearchProduct(offset: 1, query: '', isNotify: false);

    categoryController.getCategoryList(true);
    brandController.getBrandList(offset: 1, isUpdate: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _narrow() {
    final search = context.read<SearchProductController>();
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ClearanceProductFilterDialog(
            authorList: search.authorsList,
            publishingHouse: search.publishingHouseList,
            applyFilter: () => applyFilter(context: context),
            fromShop: false));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.clearanceSearchProductModel;

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('clearance_sale', context) ?? '',
      controller: _scrollController,
      actions: [
        LavkooRoundButton(
            icon: Icons.tune_rounded,
            label: getTranslated('filter', context) ?? '',
            onTap: _narrow),
      ],
      onRefresh: () async {
        _searchController.clear();
        await context
            .read<ProductController>()
            .getClearanceSearchProduct(offset: 1, query: '', isNotify: false);
      },
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: LavkooSearchField(
                controller: _searchController,
                hint: getTranslated('search_products', context) ?? '',
                onChanged: controller.setSearchText,
                onSearch: (_) {
                  if (controller.isSearchActive) {
                    controller.toggleSearchActive();
                  }
                  onClick(context, controller, _searchController);
                },
                onClear: () {
                  if (controller.isSearchActive) {
                    onClick(context, controller, _searchController);
                  } else {
                    controller.setSearchText('');
                  }
                }),
          ),
        ),
        if (found == null || controller.isSearchLoading)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 5, height: 180))
        else if (found.products?.isEmpty ?? true)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(isNoInternet: false))
        else
          LavkooPager(
            controller: _scrollController,
            onPaginate: (offset) async => applyFilter(
                context: context, fromPagination: true, offset: offset),
            totalSize: found.totalSize,
            offset: found.offset,
            sliver: LavkooProducts(products: found.products!),
          ),
      ],
    );
  }
}

void applyFilter(
    {required BuildContext context, bool fromPagination = false, int? offset}) {
  final brandProvider = Provider.of<BrandController>(context, listen: false);
  final categoryProvider =
      Provider.of<CategoryController>(context, listen: false);
  final searchProvider =
      Provider.of<SearchProductController>(context, listen: false);
  final productController =
      Provider.of<ProductController>(context, listen: false);

  if (productController.isSearchLoading) return;

  (brandProvider.selectedBrandIds.isEmpty &&
              categoryProvider.selectedCategoryIds.isEmpty) &&
          searchProvider.selectedSellerAuthorIds.isEmpty &&
          searchProvider.sellerPublishingHouseIds.isEmpty &&
          (searchProvider.productTypeIndex != 0 &&
              searchProvider.productTypeIndex != 1 &&
              searchProvider.productTypeIndex != 2)
      ? null
      : searchProvider.setFilterApply(isFiltered: true);
  List<int> selectedBrandIdsList = [];
  List<int> selectedCategoryIdsList = [];

  for (CategoryModel category in categoryProvider.categoryList) {
    if (category.isSelected!) {
      selectedCategoryIdsList.add(category.id!);
    }
  }

  for (CategoryModel category in categoryProvider.categoryList) {
    for (SubCategory subCategory in category.subCategories ?? []) {
      if (subCategory.isSelected!) {
        selectedCategoryIdsList.add(subCategory.id!);
      }
    }
  }

  for (BrandModel brand in brandProvider.brandList) {
    if (brand.checked!) {
      selectedBrandIdsList.add(brand.id!);
    }
  }

  String selectedCategoryId = selectedCategoryIdsList.isNotEmpty
      ? jsonEncode(selectedCategoryIdsList)
      : '[]';
  String selectedBrandId =
      selectedBrandIdsList.isNotEmpty ? jsonEncode(selectedBrandIdsList) : '[]';
  String selectedAuthorId = searchProvider.selectedSellerAuthorIds.isNotEmpty
      ? jsonEncode(searchProvider.selectedSellerAuthorIds)
      : searchProvider.selectedAuthorIds.isNotEmpty
          ? jsonEncode(searchProvider.selectedAuthorIds)
          : '[]';
  String selectedPublishingId =
      searchProvider.sellerPublishingHouseIds.isNotEmpty
          ? jsonEncode(searchProvider.sellerPublishingHouseIds)
          : searchProvider.publishingHouseIds.isNotEmpty
              ? jsonEncode(searchProvider.publishingHouseIds)
              : '[]';

  if (fromPagination) {
    productController.getClearanceSearchProduct(
        query: productController.isSearchActive
            ? productController.searchText ?? ''
            : '',
        categoryIds: selectedCategoryId,
        brandIds: selectedBrandId,
        authorIds: selectedAuthorId,
        publishingIds: selectedPublishingId,
        offset: offset ?? 1,
        productType: searchProvider.productTypeIndex == 0
            ? 'all'
            : searchProvider.productTypeIndex == 1
                ? 'physical'
                : 'digital',
        offerType: 'clearance_sale',
        fromPaginantion: fromPagination);
  } else {
    if (context.mounted) Navigator.pop(context);

    productController
        .getClearanceSearchProduct(
            query: productController.isSearchActive
                ? productController.searchText ?? ''
                : '',
            categoryIds: selectedCategoryId,
            brandIds: selectedBrandId,
            authorIds: selectedAuthorId,
            publishingIds: selectedPublishingId,
            offset: 1,
            productType: searchProvider.productTypeIndex == 0
                ? 'all'
                : searchProvider.productTypeIndex == 1
                    ? 'physical'
                    : 'digital',
            offerType: 'clearance_sale')
        .then((value) {
      if (value.response?.statusCode == 200) {
        productController.isFilterActive = true;
      }
    });
  }
}

void onClick(BuildContext context, ProductController productController,
    TextEditingController searchController) {
  if (searchController.text.isEmpty && !productController.isSearchActive) {
    showCustomSnackBarWidget(
        getTranslated('type_something_to_search_for_products', context),
        context,
        snackBarType: SnackBarType.warning);
  } else if (!productController.isSearchActive &&
      !productController.isSearchLoading) {
    productController.setSearchText(searchController.text.trim());
    productController.getClearanceSearchProduct(
        offset: 1, query: productController.searchText!);
    productController.toggleSearchActive();
  } else if (!productController.isSearchLoading) {
    searchController.text = '';
    productController.setSearchText('');
    productController.toggleSearchActive();
    productController.getClearanceSearchProduct(offset: 1, query: '');
  }
}
