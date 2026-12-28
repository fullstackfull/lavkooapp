import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/cleared_products.dart';
import 'package:syriapharmacy/features/clearance_sale/widgets/nothing_cleared.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Everything one shop clears, under the awning of that shop.
class ClearanceSaleShopProductScreen extends StatefulWidget {
  final String slug;
  const ClearanceSaleShopProductScreen({super.key, required this.slug});

  @override
  State<ClearanceSaleShopProductScreen> createState() =>
      _ClearanceSaleShopProductScreenState();
}

class _ClearanceSaleShopProductScreenState
    extends State<ClearanceSaleShopProductScreen> {
  final ScrollController _scrolling = ScrollController();
  final TextEditingController _written = TextEditingController();
  late final NarrowedProducts _found;

  @override
  void initState() {
    super.initState();
    _found = NarrowedProducts(
      (words, narrowing, offset) => context
          .read<ShopController>()
          .clearedProductsOf(widget.slug,
              words: words, narrowing: narrowing, offset: offset),
      storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>(),
    )..addListener(_redraw);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _found.askFor();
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
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>();
    final shop =
        shops.shopName ?? shops.sellerInfoModel?.seller?.shop?.name ?? '';

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('clearance_sale', context)!,
      subtitle: shop.isEmpty ? null : shop,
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
        if (shop.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
              child: ShopAwning(name: shop, height: 30),
            ),
          ),
        FoundProducts(
          found: _found,
          scrolling: _scrolling,
          offer: whatASellerOffers,
          nothing: NothingCleared(found: _found, written: _written),
          bones: ClearedProducts.bones(),
          list: (products) =>
              ClearedProducts(products: products, place: 'clearance-of-a-shop'),
        ),
      ],
    );
  }
}
