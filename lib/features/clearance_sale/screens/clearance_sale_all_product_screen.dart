import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/cleared_products.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/nothing_cleared.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Everything the shop clears, each thing with its tag.
class ClearanceSaleAllProductScreen extends StatefulWidget {
  const ClearanceSaleAllProductScreen({super.key});

  @override
  State<ClearanceSaleAllProductScreen> createState() =>
      _ClearanceSaleAllProductScreenState();
}

class _ClearanceSaleAllProductScreenState
    extends State<ClearanceSaleAllProductScreen> {
  final ScrollController _scrolling = ScrollController();
  final TextEditingController _written = TextEditingController();
  late final NarrowedProducts _found;

  @override
  void initState() {
    super.initState();
    _found = NarrowedProducts(
      (words, narrowing, offset) => context
          .read<ProductController>()
          .clearedProducts(words: words, narrowing: narrowing, offset: offset),
      storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>(),
    )..addListener(_redraw);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _found.askFor();
      final departments = context.read<CategoryController>();
      final brands = context.read<BrandController>();
      if (departments.categoryList.isEmpty) departments.getCategoryList(true);
      if (brands.brandList.isEmpty) brands.getBrandList(offset: 1);
    });
  }

  @override
  void dispose() {
    _scrolling.dispose();
    _written.dispose();
    _found.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) => LavkooPage(
        screen: 'shop-offers',
        title: getTranslated('clearance_sale', context)!,
        controller: _scrolling,
        isEmpty: _found.hasCome && _found.products.isEmpty,
        onRefresh: _found.askFor,
        field: LavkooSearchField(
          controller: _written,
          hint: getTranslated('search_products', context)!,
          onClear: () => _found.askFor(words: ''),
          onSearch: (words) => _found.askFor(words: words.trim()),
        ),
        slivers: [
          FoundProducts(
            found: _found,
            scrolling: _scrolling,
            offer: whatThisListOffers,
            onQuestions: () => askWhatNarrows(context,
                words: _found.words, offer: ProductController.clearanceOffer),
            nothing: NothingCleared(found: _found, written: _written),
            bones: ClearedProducts.bones(),
            list: (products) =>
                ClearedProducts(products: products, place: 'clearance'),
          ),
        ],
      );
}
