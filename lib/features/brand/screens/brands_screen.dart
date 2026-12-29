import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/brand/widgets/brand_register.dart';
import 'package:syriapharmacy/features/brand/widgets/brand_wall.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Every brand the shop sells: on the wall by how much there is of each, or in the register by their names.
class BrandsView extends StatefulWidget {
  const BrandsView({super.key});

  @override
  State<BrandsView> createState() => _BrandsViewState();
}

class _BrandsViewState extends State<BrandsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BrandController>().getEveryBrand();
    });
  }

  void _open(BrandModel brand) => RouterHelper.getBrandCategoryRoute(
      action: RouteAction.push,
      isBrand: true,
      id: brand.id,
      name: brand.name,
      image: brand.displayImageUrl);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrandController>();
    final brands = controller.brandListSorted;

    return LavkooPage(
      screen: 'shop-brands',
      isNamedByItsHead: true,
      title: getTranslated('all_brand', context)!,
      isEmpty: brands?.isEmpty ?? false,
      onRefresh: () => controller.getBrandList(offset: 1),
      slivers: [
        LavkooPinned(
          height: 68,
          child: LavkooSegments(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            labels: [
              for (final order in BrandOrder.values)
                getTranslated(order.words, context)!,
            ],
            index: controller.order.index,
            onSelect: (at) => controller.sortBrandList(BrandOrder.values[at]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        if (brands == null)
          const SliverToBoxAdapter(
              child:
                  LavkooIfReached(child: LavkooSkeleton(count: 5, height: 128)))
        else if (brands.isEmpty)
          SliverToBoxAdapter(
            child: LavkooEmpty(
                scene: LavkooScene.shelf,
                title: getTranslated('no_brand_to_show', context)!),
          )
        else if (controller.order == BrandOrder.mostProducts)
          BrandWall(brands: brands, onOpen: _open)
        else
          BrandRegister(brands: brands, onOpen: _open),
      ],
    );
  }
}
