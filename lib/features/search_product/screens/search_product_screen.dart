import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/widgets/partial_matched_widget.dart';
import 'package:syriapharmacy/features/search_product/widgets/search_product_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:provider/provider.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.words});

  /// What is looked for as soon as the page opens.
  final String? words;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  ScrollController scrollController = ScrollController();
  @override
  void initState() {
    Provider.of<SearchProductController>(context, listen: false)
        .cleanSearchProduct();
    Provider.of<SearchProductController>(context, listen: false)
        .initHistoryList();
    Provider.of<SearchProductController>(context, listen: false)
        .setInitialFilerData();

    Provider.of<CategoryController>(context, listen: false)
        .resetChecked(null, false);
    Provider.of<SearchProductController>(context, listen: false)
        .setFilterApply(isFiltered: false, isSorted: false, isUpdate: false);
    Provider.of<CategoryController>(context, listen: false)
        .selectedCategoryIds
        .clear();
    Provider.of<BrandController>(context, listen: false)
        .selectedBrandIds
        .clear();
    Provider.of<SearchProductController>(context, listen: false)
        .selectedSellerAuthorIds
        .clear();
    Provider.of<SearchProductController>(context, listen: false)
        .sellerPublishingHouseIds
        .clear();
    Provider.of<SearchProductController>(context, listen: false)
        .publishingHouseIds
        .clear();
    Provider.of<SearchProductController>(context, listen: false)
        .selectedAuthorIds
        .clear();
    super.initState();
    if (widget.words?.trim() case final words? when words.isNotEmpty) {
      // After the frame: the field of the page is there then, and shows what is looked for.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<SearchProductController>()
          ..saveSearchAddress(words)
          ..searchProduct(query: words, offset: 1);
      });
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  /// Back leaves the results first, and the page after them.
  void _back() {
    final search = context.read<SearchProductController>();
    if (search.searchedProduct != null) {
      search.cleanSearchProduct(notify: true);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProductController>();
    final found = search.searchedProduct;
    final isAsked = found != null && search.isClear;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: LavkooPage(
        screen: 'shop-search',
        title: getTranslated('search_product', context)!,
        controller: scrollController,
        onBack: _back,
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: SearchSuggestion(),
            ),
          ),
          if (search.isLoading && found == null)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 8),
                child: ProductShimmer(isHomePage: false, isEnabled: true),
              ),
            )
          else if (isAsked &&
              ((found.products?.isNotEmpty ?? false) ||
                  search.isSortingApplied ||
                  search.isFilterApplied))
            SearchProductWidget(scrollController: scrollController)
          else if (isAsked)
            const SliverFillRemaining(
                hasScrollBody: false,
                child: NoInternetOrDataScreenWidget(isNoInternet: false))
          else
            SliverToBoxAdapter(child: _Ideas(search: search)),
        ],
      ),
    );
  }
}

/// What to look for, before anything was written: what the customer looked for before, what others do, and the shelves of the shop.
class _Ideas extends StatelessWidget {
  const _Ideas({required this.search});

  final SearchProductController search;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final tags =
        context.watch<SplashController>().configModel?.popularTags ?? const [];
    final categories = context.watch<CategoryController>().categoryList;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (search.historyList.isNotEmpty) ...[
        LavkooHeading(
          getTranslated('search_history', context)!,
          trailing: TextButton(
            onPressed: search.clearSearchAddress,
            child: Text(getTranslated('clear_all', context)!,
                style: textBold.copyWith(fontSize: 13.5, color: palette.error)),
          ),
        ),
        LavkooRows(children: [
          for (final (index, word) in search.historyList.indexed)
            LavkooRow(
              icon: Icons.history_rounded,
              title: word,
              onTap: () => search.searchProduct(query: word, offset: 1),
              trailing: IconButton(
                tooltip: getTranslated('remove', context),
                icon: Icon(Icons.close_rounded,
                    size: 19, color: palette.mutedText),
                onPressed: () => search.removeSearchAddress(index),
              ),
            ),
        ]),
      ],
      if (tags.isNotEmpty) ...[
        LavkooHeading(getTranslated('popular_tag', context)!),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final tag in tags)
              LavkooChip(tag.tag ?? '',
                  isOn: false,
                  onTap: () =>
                      search.searchProduct(query: tag.tag ?? '', offset: 1)),
          ]),
        ),
      ],
      if (categories.isNotEmpty) ...[
        LavkooHeading(getTranslated('CATEGORY', context)!),
        SizedBox(
          height: 96 + MediaQuery.textScalerOf(context).scale(40),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final category = categories[index];

              return SizedBox(
                width: 92,
                child: LavkooTile(
                  name: category.name ?? '',
                  picture: CustomImageWidget(
                      image: category.displayImageUrl ?? '',
                      fit: BoxFit.contain),
                  onTap: () => RouterHelper.getBrandCategoryRoute(
                      action: RouteAction.push,
                      isBrand: false,
                      id: category.id,
                      name: category.name,
                      categoryModel: category,
                      isAllProduct: true),
                ),
              );
            },
          ),
        ),
      ],
    ]);
  }
}
