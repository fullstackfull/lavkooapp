import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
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

  void _bootstrap(CategoryController categoryController) {
    if (_bootstrapped || categoryController.categoryList.isEmpty) return;
    _bootstrapped = true;
    final firstCategory = categoryController.categoryList[0];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      categoryController.getCategoryPageHeaderData(firstCategory.id!);
      Provider.of<ProductController>(context, listen: false)
          .initBrandOrCategoryProductList(
        isBrand: false,
        id: firstCategory.id,
        offset: 1,
      );
    });
  }

  void _selectCategory(BuildContext context, int index) {
    final categoryProvider =
        Provider.of<CategoryController>(context, listen: false);
    final category = categoryProvider.categoryList[index];
    categoryProvider.getCategoryPageHeaderData(category.id!);
    categoryProvider.onChangeSelectedIndex(index);
    Provider.of<ProductController>(context, listen: false)
        .initBrandOrCategoryProductList(
      isBrand: false,
      id: category.id,
      offset: 1,
    );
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
          height: 112,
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
            trailing: LavkooAll(
                note: selected.totalProductCount == null
                    ? null
                    : countedWords(
                        context, selected.totalProductCount!, 'items'),
                onTap: () => _openPlp(selected)),
          ),
        ),
        if (parts.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 132,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  mainAxisExtent:
                      116 + 8 + MediaQuery.textScalerOf(context).scale(56)),
              itemCount: parts.length,
              itemBuilder: (context, index) => SubCategoryTile(
                      sub: parts[index],
                      onTap: () => _openPlp(selected,
                          id: parts[index].id, name: parts[index].name))
                  .animateListEntrance(index),
            ),
          ),
        // The first of the category's own products, and the way to the rest.
        Consumer<ProductController>(builder: (context, productController, _) {
          final products =
              productController.brandOrCategoryProductList?.products;
          if (products == null || products.isEmpty) {
            return const SliverToBoxAdapter(child: SizedBox.shrink());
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

/// The categories of the shop by their pictures; the one in sight is framed, and comes to the middle of the row.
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
  static const double _step = 88;
  final ScrollController _controller = ScrollController();

  @override
  void didUpdateWidget(_Shelves old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index || !_controller.hasClients) return;
    final position = _controller.position;
    final motion = LavkooMotion.of(context);
    final to = (widget.index * _step - (position.viewportDimension - _step) / 2)
        .clamp(0.0, position.maxScrollExtent);
    if (motion.duration == Duration.zero) {
      _controller.jumpTo(to);
    } else {
      _controller.animateTo(to, duration: motion.duration, curve: motion.curve);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return ListView.builder(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemExtent: _step,
      itemCount: widget.categories.length,
      itemBuilder: (context, index) {
        final category = widget.categories[index];
        final isOn = index == widget.index;

        return Semantics(
          button: true,
          selected: isOn,
          child: InkWell(
            onTap: () => widget.onSelect(index),
            borderRadius: look.innerCorners,
            child: Column(children: [
              AnimatedContainer(
                duration: LavkooMotion.of(context).duration * .6,
                width: 64,
                height: 64,
                padding: EdgeInsets.all(isOn ? 4 : 3),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surface,
                    border: Border.all(
                        color: isOn ? palette.primary : palette.border,
                        width: isOn ? 2.4 : 1)),
                child: ClipOval(
                    child: CustomImageWidget(
                        image: category.displayImageUrl ?? '')),
              ),
              const SizedBox(height: 6),
Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child:               Text(category.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (isOn ? textBold : textMedium).copyWith(
                      fontSize: 12.5,
                      height: 1.4,
                      color: isOn ? palette.primary : palette.mutedText))),
            ]),
          ),
        );
      },
    );
  }
}

/// A part of a category: its picture whole, its name and its real number of products.
class SubCategoryTile extends StatelessWidget {
  const SubCategoryTile({super.key, required this.sub, required this.onTap});

  final SubCategory sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LavkooTile(
        name: sub.name ?? '',
        note: sub.totalProductCount == null
            ? null
            : countedWords(context, sub.totalProductCount!, 'items'),
        picture: (sub.displayImageUrl?.isNotEmpty ?? false)
            ? CustomImageWidget(
                image: sub.displayImageUrl!, fit: BoxFit.contain)
            : Icon(Icons.category_outlined,
                size: 34, color: LavkooLook.of(context).palette.mutedText),
        onTap: onTap,
      );
}
