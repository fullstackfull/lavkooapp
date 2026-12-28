import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:provider/provider.dart';

/// The Direction B category landing: compact sibling tabs on top, the selected
/// parent's children as a full-width visual grid, the category's own campaign
/// banner, and a rail of its real products — one connected hierarchy instead of
/// a permanent sidebar.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key,this.showBackButton = false});
  final bool showBackButton;
  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  /// The landing is built eagerly inside the dashboard's IndexedStack, often
  /// before the category list has arrived — so the first category's header and
  /// products are requested from the builder, once, when the list exists.
  bool _bootstrapped = false;

  @override
  void initState() {
    Provider.of<CategoryController>(context, listen: false)
        .onChangeSelectedIndex(0, isUpdate: false);
    super.initState();
  }

  /// The page of a brand or of a part of a category, opened over this one, leaves its own products in
  /// the list both read.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isInFront = ModalRoute.isCurrentOf(context) ?? true;
    if (!isInFront || !_bootstrapped) return;
    final categories = context.read<CategoryController>();
    final chosen =
        categories.categoryList.elementAtOrNull(categories.categorySelectedIndex ?? 0);
    if (chosen == null ||
        context
            .read<ProductController>()
            .isShelfOf(isBrand: false, id: chosen.id)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _askForProducts(chosen);
    });
  }

  void _bootstrap(CategoryController categoryController) {
    if (_bootstrapped || categoryController.categoryList.isEmpty) return;
    _bootstrapped = true;
    final firstCategory = categoryController.categoryList[0];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      categoryController.getCategoryPageHeaderData(firstCategory.id!);
      _askForProducts(firstCategory);
    });
  }

  void _askForProducts(CategoryModel category) => context
      .read<ProductController>()
      .initBrandOrCategoryProductList(isBrand: false, id: category.id, offset: 1);

  void _selectCategory(BuildContext context, int index) {
    final categoryProvider =
        Provider.of<CategoryController>(context, listen: false);
    final category = categoryProvider.categoryList[index];
    categoryProvider.getCategoryPageHeaderData(category.id!);
    categoryProvider.onChangeSelectedIndex(index);
    _askForProducts(category);
  }

  void _openPlp(CategoryModel parent, {int? id, String? name}) {
    RouterHelper.getBrandCategoryRoute(
      action: RouteAction.push,
      isBrand: false,
      id: id ?? parent.id,
      name: name ?? parent.name,
      categoryModel: parent,
      isAllProduct: id == null,
      bannerImageUrl: Provider.of<CategoryController>(context, listen: false)
          .getBannerForCategory(parent.id),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryController>();
    final list = categories.categoryList;
    final title = getTranslated('CATEGORY', context)!;
    final toSearch = LavkooRoundButton(
        icon: Icons.search_rounded,
        label: getTranslated('search_product', context)!,
        onTap: () => RouterHelper.getSearchRoute(action: RouteAction.push));

    if (list.isEmpty) {
      return LavkooPage(
          screen: 'shop-categories',
          title: title,
          hasBack: widget.showBackButton,
          actions: [toSearch],
          slivers: const [
            SliverToBoxAdapter(child: LavkooSkeleton(count: 5, height: 96)),
          ]);
    }

    _bootstrap(categories);
    final int at = categories.categorySelectedIndex ?? 0;
    final CategoryModel selected = list[at];
    final parts = selected.subCategories ?? const <SubCategory>[];

    return LavkooPage(
      screen: 'shop-categories',
      title: title,
      controller: _scrollController,
      hasBack: widget.showBackButton,
      actions: [toSearch],
      slivers: [
        LavkooPinned(
          child: _Shelves(
              categories: list,
              index: at,
              onSelect: (index) => _selectCategory(context, index)),
        ),
        SliverToBoxAdapter(
            child: CategoryHeroWidget(
                categoryId: selected.id, categoryName: selected.name)),
        SliverToBoxAdapter(
          child: LavkooHeading(
            selected.name ?? '',
            trailing: selected.totalProductCount == 0
                ? null
                : LavkooAll(
                    note: selected.totalProductCount == null
                        ? null
                        : countedWords(
                            context, selected.totalProductCount!, 'items'),
                    onTap: () => _openPlp(selected)),
          ),
        ),
        if (parts.isNotEmpty)
          SliverToBoxAdapter(
            child: LavkooArches(
              count: parts.length,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              arch: (index, width) => SubCategoryArch(
                sub: parts[index],
                width: width,
                onTap: () => _openPlp(selected,
                    id: parts[index].id, name: parts[index].name),
              ),
            ),
          ),
        // The first of the category's own products, and the way to the rest.
        Consumer<ProductController>(builder: (context, productController, _) {
          final products =
              productController.brandOrCategoryProductList?.products;
          if (products == null) {
            return const SliverToBoxAdapter(child: ProductShimmer());
          }
          if (products.isEmpty) {
            return SliverToBoxAdapter(
              child: parts.isEmpty
                  ? LavkooEmpty(
                      scene: LavkooScene.shelf,
                      size: 150,
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                      title:
                          getTranslated('no_products_in_this_category', context)!)
                  : null,
            );
          }

          return SliverMainAxisGroup(slivers: [
            SliverToBoxAdapter(
                child: LavkooHeading(getTranslated('all_products', context)!)),
            LavkooProducts(products: products.take(8).toList()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: CustomButton(
                    isBorder: true,
                    buttonText: getTranslated('VIEW_ALL', context),
                    onTap: () => _openPlp(selected)),
              ),
            ),
          ]);
        }),
      ],
    );
  }
}

/// The categories of the shop, each with its photograph; the one in sight is lit and comes to the
/// middle of the row.
class _Shelves extends StatefulWidget {
  const _Shelves(
      {required this.categories, required this.index, required this.onSelect});

  final List<CategoryModel> categories;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  State<_Shelves> createState() => _ShelvesState();
}

class _ShelvesState extends State<_Shelves> {
  static const double _photo = 32;
  final GlobalKey _chosen = GlobalKey();

  @override
  void didUpdateWidget(_Shelves old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chosen = _chosen.currentContext;
      if (chosen == null || !chosen.mounted) return;
      final motion = LavkooMotion.of(chosen);
      Scrollable.ensureVisible(chosen,
          alignment: .5,
          duration: motion.distance > 0 ? motion.duration : Duration.zero,
          curve: motion.curve);
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final (index, category) in widget.categories.indexed)
            Padding(
              key: index == widget.index ? _chosen : null,
              padding: EdgeInsetsDirectional.only(start: index > 0 ? 8 : 0),
              child: LavkooChip(
                category.name ?? '',
                isOn: index == widget.index,
                leading: LavkooMedal(
                  size: _photo,
                  child: LavkooPictureOrLetter(
                      name: category.name ?? '',
                      picture: category.displayImageUrl),
                ),
                onTap: () => widget.onSelect(index),
              ),
            ),
        ]),
      );
}

/// A part of a category: its photograph in an arch, its name and its real number of products.
class SubCategoryArch extends StatelessWidget {
  const SubCategoryArch({
    super.key,
    required this.sub,
    required this.width,
    required this.onTap,
  });

  final SubCategory sub;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LavkooArch(
        name: sub.name ?? '',
        width: width,
        picture: sub.displayImageUrl,
        note: sub.totalProductCount == null
            ? null
            : countedWords(context, sub.totalProductCount!, 'items'),
        onTap: onTap,
      );
}
