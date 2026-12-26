import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class AllTopSellerScreen extends StatefulWidget {
  final String title;
  const AllTopSellerScreen({super.key, required this.title});

  @override
  State<AllTopSellerScreen> createState() => _AllTopSellerScreenState();
}

class _AllTopSellerScreenState extends State<AllTopSellerScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    Provider.of<ShopController>(context, listen: false)
        .setSellerType('all', notify: false);
  }

  /// Which slice of the marketplace is on screen: all shops, the highest rated, or the ones that just opened.
  static const Map<String, String> _segments = {
    'all': 'all_vendors',
    'top': 'top_rated_vendors',
    'new': 'new_vendors',
  };

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>();
    final model = shops.filteredSellerModel;
    final sellers = model?.sellers;

    return LavkooPage(
      screen: 'shop-vendors',
      title: getTranslated(
              widget.title.isNotEmpty ? widget.title : 'our_vendors',
              context) ??
          getTranslated('our_vendors', context)!,
      controller: scrollController,
      slivers: [
        LavkooPinned(
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            children: [
              for (final segment in _segments.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: LavkooChip(getTranslated(segment.value, context) ?? '',
                      isOn: shops.sellerType == segment.key,
                      onTap: () => shops.setSellerType(segment.key)),
                ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        if (sellers == null)
          const SliverToBoxAdapter(
              child: LavkooSkeleton(count: 4, height: 150, hasPicture: true))
        else if (sellers.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(isNoInternet: false))
        else
          LavkooPager(
            key: ValueKey(shops.sellerType),
            controller: scrollController,
            totalSize: model!.totalSize,
            offset: model.offset,
            limit: model.limit,
            onPaginate: (offset) => shops.getFilteredSellerList(
                offset: offset, type: shops.sellerType),
            sliver: SliverList.builder(
              itemCount: sellers.length,
              itemBuilder: (context, index) => SellerCard(
                      sellerModel: sellers[index],
                      index: index,
                      length: sellers.length)
                  .animateListEntrance(index),
            ),
          ),
      ],
    );
  }
}
