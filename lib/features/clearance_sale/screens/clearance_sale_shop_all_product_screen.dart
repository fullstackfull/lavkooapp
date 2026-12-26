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
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class ClearanceSaleShopProductScreen extends StatefulWidget {
  final String slug;
  const ClearanceSaleShopProductScreen({super.key, required this.slug});

  @override
  State<ClearanceSaleShopProductScreen> createState() =>
      _ClearanceSaleShopProductScreenState();
}

class _ClearanceSaleShopProductScreenState
    extends State<ClearanceSaleShopProductScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  late String? shopName;

  @override
  void initState() {
    super.initState();

    Provider.of<ShopController>(Get.context!, listen: false)
        .disableSearch(isUpdate: false);
    shopName = Provider.of<ShopController>(context, listen: false).shopName;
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
            slug: widget.slug,
            authorList: search.sellerAuthorsList,
            publishingHouse: search.sellerPublishingHouseList,
            applyFilter: () =>
                applyShopFilter(context: context, sellerId: widget.slug)));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ShopController>();
    final isNarrowed = controller.isSearchActive || controller.isFilterActive;
    final found = isNarrowed
        ? controller.clearanceSearchProductModel
        : controller.clearanceProductModel;

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('clearance_sale', context) ?? '',
      subtitle: shopName,
      controller: _scrollController,
      actions: [
        LavkooRoundButton(
            icon: Icons.tune_rounded,
            label: getTranslated('filter', context) ?? '',
            onTap: _narrow),
      ],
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
                  onClick(context, controller, _searchController, widget.slug);
                },
                onClear: () {
                  if (controller.isSearchActive) {
                    onClick(
                        context, controller, _searchController, widget.slug);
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
            onPaginate: (offset) async => isNarrowed
                ? applyShopFilter(
                    context: context,
                    sellerId: widget.slug,
                    fromPagination: true,
                    offset: offset)
                : await controller.getClearanceShopProductList(
                    'clearance_sale', offset.toString(), widget.slug),
            totalSize: found.totalSize,
            offset: found.offset,
            sliver: LavkooProducts(products: found.products!),
          ),
      ],
    );
  }
}

void applyShopFilter(
    {required BuildContext context,
    required String sellerId,
    bool fromPagination = false,
    int? offset}) async {
  final brandProvider = Provider.of<BrandController>(context, listen: false);
  final categoryProvider =
      Provider.of<CategoryController>(context, listen: false);
  final searchProvider =
      Provider.of<SearchProductController>(context, listen: false);
  final shopController = Provider.of<ShopController>(context, listen: false);

  if (shopController.isSearchLoading) return;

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
    if (category.isSelected!) {
      if (category.subCategories != null) {
        for (int i = 0; i < category.subCategories!.length; i++) {
          selectedCategoryIdsList.add(category.subCategories![i].id!);
        }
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
    await shopController.getClearanceSearchProduct(sellerId, offset ?? 1, "",
        categoryIds: selectedCategoryId,
        brandIds: selectedBrandId,
        authorIds: selectedAuthorId,
        publishingIds: selectedPublishingId,
        productType: searchProvider.productTypeIndex == 0
            ? 'all'
            : searchProvider.productTypeIndex == 1
                ? 'physical'
                : 'digital',
        offerType: 'clearance_sale',
        fromPaginantion: fromPagination);
  } else {
    if (context.mounted) Navigator.pop(context);

    shopController
        .getClearanceSearchProduct(sellerId, 1, "",
            categoryIds: selectedCategoryId,
            brandIds: selectedBrandId,
            authorIds: selectedAuthorId,
            publishingIds: selectedPublishingId,
            productType: searchProvider.productTypeIndex == 0
                ? 'all'
                : searchProvider.productTypeIndex == 1
                    ? 'physical'
                    : 'digital',
            offerType: 'clearance_sale')
        .then((value) {
      if (value.response?.statusCode == 200) {
        shopController.isFilterActive = true;
      }
    });
  }
}

void onClick(BuildContext context, ShopController shopController,
    TextEditingController searchController, String sellerId) {
  if (searchController.text.isEmpty && !shopController.isSearchActive) {
    showCustomSnackBarWidget(
        getTranslated('type_something_to_search_for_products', context),
        context,
        snackBarType: SnackBarType.warning);
  } else if (!shopController.isSearchActive &&
      !shopController.isSearchLoading) {
    shopController.setSearchText(searchController.text.trim());
    shopController.getClearanceSearchProduct(sellerId, 1, '',
        search: shopController.searchText!);
    shopController.toggleSearchActive();
  } else if (!shopController.isSearchLoading) {
    searchController.text = '';
    shopController.setSearchText('');
    shopController.disableSearch();
  }
}
