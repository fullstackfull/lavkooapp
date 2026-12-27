import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/search_product/widgets/search_filter_bottom_sheet_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/product_filter_dialog_widget.dart';
import 'package:provider/provider.dart';

/// What a search found, under the ways to order it and to narrow it.
class SearchProductWidget extends StatelessWidget {
  const SearchProductWidget({super.key, required this.scrollController});

  /// What scrolls the page.
  final ScrollController scrollController;

  void _open(BuildContext context, Widget sheet) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet);

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProductController>();
    final found = search.searchedProduct!;
    final palette = LavkooLook.of(context).palette;
    Widget icon(IconData icon, bool isOn) => Icon(icon,
        size: 18, color: isOn ? palette.onPrimary : palette.mutedText);

    return SliverMainAxisGroup(slivers: [
      LavkooPinned(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
              child: Text(
                  countedWords(context,
                      found.totalSize ?? found.products!.length, 'items'),
                  style: textMedium.copyWith(
                      fontSize: 13.5, color: palette.mutedText)),
            ),
            LavkooChip(getTranslated('sort_by', context)!,
                isOn: search.isSortingApplied,
                leading: icon(Icons.swap_vert_rounded, search.isSortingApplied),
                onTap: () => _open(context, const SearchFilterBottomSheet())),
            const SizedBox(width: 8),
            LavkooChip(getTranslated('filter', context)!,
                isOn: search.isFilterApplied,
                leading: icon(Icons.tune_rounded, search.isFilterApplied),
                onTap: () =>
                    _open(context, const ProductFilterDialog(fromShop: false))),
          ]),
        ),
      ),
      if (found.products!.isEmpty)
        const SliverToBoxAdapter(
            child: NoInternetOrDataScreenWidget(isNoInternet: false))
      else
        LavkooPager(
          controller: scrollController,
          onPaginate: (offset) => search.searchProduct(
              query: search.searchController.text, offset: offset),
          totalSize: found.totalSize,
          offset: found.offset,
          sliver: LavkooProducts(products: found.products!),
        ),
    ]);
  }
}
