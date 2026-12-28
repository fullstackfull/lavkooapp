import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// The parts of the shop in one row, a niche for each.
class CategoryListWidget extends StatelessWidget {
  const CategoryListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CategoryController>();
    final categories = controller.categoryList;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: categories.isEmpty
          ? LavkooArchRow.bones()
          : LavkooArchRow(
              count: categories.length,
              arch: (index, width) => LavkooArch(
                name: categories[index].name ?? '',
                picture: categories[index].displayImageUrl,
                width: width,
                onTap: () => RouterHelper.getBrandCategoryRoute(
                  action: RouteAction.push,
                  isBrand: false,
                  id: categories[index].id,
                  name: categories[index].name,
                  categoryModel: categories[index],
                  isAllProduct: true,
                  bannerImageUrl:
                      controller.getBannerForCategory(categories[index].id) ??
                          categories[index].bannerFullUrl?.path,
                ),
              ),
            ),
    );
  }
}
