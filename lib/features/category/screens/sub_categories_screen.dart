import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/category/screens/category_screen.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class SubCategoriesScreen extends StatefulWidget {
  final CategoryModel category;

  const SubCategoriesScreen({super.key, required this.category});

  @override
  State<SubCategoriesScreen> createState() => _SubCategoriesScreenState();
}

class _SubCategoriesScreenState extends State<SubCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    // ✅ جلب البانر والـ sub categories إذا لم تكن موجودة
    final categoryController = Provider.of<CategoryController>(context, listen: false);
    if (widget.category.bannerFullUrl?.path == null ||
        widget.category.subCategories?.isEmpty == true) {
      categoryController.getCategoryPageHeaderData(widget.category.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryController>();
    // The controller's own copy is the fresher of the two.
    final category = categories.categoryList.firstWhere(
        (one) => one.id == widget.category.id,
        orElse: () => widget.category);
    final banner = category.bannerFullUrl?.path;
    final parts = category.subCategories ?? const [];

    return LavkooPage(
      title: category.name ?? '',
      subtitle: getTranslated('sub_categories', context),
      slivers: [
        SliverToBoxAdapter(
            child: CategoryHeroWidget(
                categoryId: category.id,
                categoryName: category.name,
                initialImage: banner)),
        if (parts.isEmpty && !categories.hasHeaderFor(category.id))
          const SliverToBoxAdapter(child: LavkooSkeleton())
        else if (parts.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CustomButton(
                buttonText: getTranslated('all_products', context),
                onTap: () => RouterHelper.getBrandCategoryRoute(
                    action: RouteAction.push,
                    isBrand: false,
                    id: category.id,
                    name: category.name,
                    categoryModel: category,
                    isAllProduct: true,
                    bannerImageUrl: banner),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 14,
                  mainAxisExtent:
                      186 + MediaQuery.textScalerOf(context).scale(56)),
              itemCount: parts.length,
              itemBuilder: (context, index) => SubCategoryTile(
                sub: parts[index],
                onTap: () => RouterHelper.getBrandCategoryRoute(
                    action: RouteAction.push,
                    isBrand: false,
                    id: parts[index].id,
                    name: parts[index].name,
                    subCategory: parts[index],
                    bannerImageUrl: banner),
              ),
            ),
          ),
      ],
    );
  }
}
