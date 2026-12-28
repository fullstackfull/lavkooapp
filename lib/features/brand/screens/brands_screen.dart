import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:provider/provider.dart';

/// Every brand the shop sells, in the order the customer asks for.
class BrandsView extends StatefulWidget {
  const BrandsView({super.key});

  @override
  State<BrandsView> createState() => _BrandsViewState();
}

class _BrandsViewState extends State<BrandsView> {
  static const double _edge = 16;
  static const double _gap = 10;

  /// The narrowest a brand's pane is before there is one fewer beside it.
  static const double _least = 150;

  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brands = context.watch<BrandController>();
    final list = brands.brandListSorted ?? const [];
    final total = brands.brandModel?.totalSize;
    final room = MediaQuery.sizeOf(context).width - _edge * 2;
    final columns = math.max(2, (room + _gap) ~/ (_least + _gap));
    final width = (room - _gap * (columns - 1)) / columns;

    return LavkooPage(
      screen: 'shop-brands',
      title: getTranslated('all_brand', context)!,
      controller: _scrollController,
      slivers: [
        LavkooPinned(
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            children: [
              for (final (index, (label, isOn)) in [
                ('top_brand', brands.isTopBrand),
                ('alphabetically_az', brands.isAZ),
                ('alphabetically_za', brands.isZA),
              ].indexed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: LavkooChip(getTranslated(label, context)!,
                      isOn: isOn, onTap: () => brands.sortBrandList(index)),
                ),
            ],
          ),
        ),
        if (list.isEmpty)
          SliverToBoxAdapter(
            child: brands.brandModel == null
                ? const LavkooSkeleton(count: 5, height: 96)
                : const NoInternetOrDataScreenWidget(isNoInternet: false),
          )
        else
          LavkooPager(
            controller: _scrollController,
            totalSize: total,
            offset: brands.brandModel?.offset,
            onPaginate: (offset) => brands.getBrandList(offset: offset),
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(_edge, 6, _edge, 0),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: _gap,
                    crossAxisSpacing: _gap,
                    mainAxisExtent: LavkooBrand.heightOf(context, width,
                        names: list.map((brand) => brand.name ?? ''))),
                itemCount: list.length,
                itemBuilder: (context, index) => LavkooBrand(
                  name: list[index].name ?? '',
                  mark: list[index].displayImageUrl,
                  onTap: () => RouterHelper.getBrandCategoryRoute(
                      action: RouteAction.push,
                      isBrand: true,
                      id: list[index].id,
                      name: list[index].name,
                      image: list[index].displayImageUrl),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
