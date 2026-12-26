import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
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
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 140,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    mainAxisExtent:
                        128 + MediaQuery.textScalerOf(context).scale(38)),
                itemCount: list.length,
                itemBuilder: (context, index) => LavkooTile(
                  name: list[index].name ?? '',
                  picture: CustomImageWidget(
                      image: list[index].displayImageUrl ?? '',
                      fit: BoxFit.contain),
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
