import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:lottie/lottie.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:provider/provider.dart';

class BrandAndCategoryProductScreen extends StatefulWidget {
  final bool isBrand;
  final int? id;
  final String? name;
  final String? image;
  final CategoryModel? categoryModel;
  final SubCategory? subCategory;
  final bool isInsideSubSubCategory;
  final bool isAllProduct;
  final String? bannerImageUrl;

  const BrandAndCategoryProductScreen(
      {super.key,
      required this.isBrand,
      required this.id,
      required this.name,
      this.image,
      this.subCategory,
      this.isInsideSubSubCategory = false,
      this.categoryModel,
      this.isAllProduct = false,
        this.bannerImageUrl, // 2. أضفه هنا
      });

  @override
  State<BrandAndCategoryProductScreen> createState() =>
      _BrandAndCategoryProductScreenState();
}

class _BrandAndCategoryProductScreenState
    extends State<BrandAndCategoryProductScreen> {
  final TextEditingController searchTextEditingController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();
  late List<SubSubCategory>? subSubCategoryList;
  late List<SubCategory>? subCategoryList;

  /// Hierarchy this screen resolved for itself when the caller passed only an id — a banner,
  /// a theme section or a deep link knows the category's id, not its family.
  CategoryModel? _resolvedCategory;
  SubCategory? _resolvedSub;

  /// The names ABOVE the current category, top first — "Beauty / Skin Care" over Cleansers.
  List<_TrailStop> _trail = const [];

  /// The approved sort/filter chips' state. When any is set the grid is fed by
  /// the filter endpoint (the only sort-capable listing API), scoped to the
  /// category the shopper is looking at; cleared, it returns to the plain list.
  String? _sortText;
  String? _priceMin;
  String? _priceMax;
  bool get _filtered =>
      _sortText != null || _priceMin != null || _priceMax != null;

  /// Bumped whenever the applied filter changes, so a page still in flight for
  /// the previous filter can tell that its results are stale.
  Object _filterToken = Object();

  /// This page's own filtered results.
  ///
  /// Drilling into a subcategory pushes a second copy of this screen, and the
  /// filter controller is app-scoped — one `searchedProduct` for both. Holding
  /// the model this page fetched is what stops the page underneath redrawing
  /// with the deeper page's products, and what makes it still correct when the
  /// shopper comes back. The controller replaces the model on every fresh
  /// query rather than mutating it, so the copy kept here stays whole.
  ProductModel? _filterResults;
  bool _filterLoading = false;

  static const List<String> sortKeys = [
    'latest_products',
    'alphabetically_az',
    'alphabetically_za',
    'low_to_high_price',
    'high_to_low_price',
  ];
  static const List<String> sortValues = [
    'latest',
    'a-z',
    'z-a',
    'low-high',
    'high-low',
  ];

  Future<void> _applyFilters() async {
    final Object token = Object();
    _filterToken = token;
    final SearchProductController searchController =
        Provider.of<SearchProductController>(context, listen: false);
    final int? id =
        Provider.of<ProductController>(context, listen: false)
                .selectedCategoryId ??
            widget.id;
    setState(() {
      _filterLoading = true;
      _filterResults = null;
    });
    await searchController.searchProduct(
      query: searchTextEditingController.text.trim(),
      updateSearchField: false,
      categoryIds: widget.isBrand ? null : '[$id]',
      brandIds: widget.isBrand ? '[$id]' : null,
      sort: _sortText ?? 'default',
      priceMin: _priceMin ?? '',
      priceMax: _priceMax ?? '',
      offset: 1,
    );
    // The shopper changed the filter, or left, while this was in flight.
    if (!mounted || token != _filterToken) {
      return;
    }
    setState(() {
      _filterResults = searchController.searchedProduct;
      _filterLoading = false;
    });
  }

  void _clearFilters() {
    _filterToken = Object();
    setState(() {
      _sortText = null;
      _priceMin = null;
      _priceMax = null;
      _filterResults = null;
      _filterLoading = false;
    });
  }

  Future<void> _openFilterSheet() async {
    final asked = await showModalBottomSheet<_Filter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _FilterSheet(sort: _sortText, from: _priceMin, to: _priceMax),
    );
    if (asked == null || !mounted) return;
    _sortText = asked.sort;
    _priceMin = asked.from;
    _priceMax = asked.to;
    if (_filtered) {
      _applyFilters();
    } else {
      _clearFilters();
    }
  }

  /// Looks for what is written among the products of the page, or shows them all again when nothing is.
  void _search(ProductController productController) {
    if (_filtered) {
      _applyFilters();
      return;
    }
    productController.initBrandOrCategoryProductList(
        isBrand: widget.isBrand,
        id: productController.selectedCategoryId,
        searchProduct: searchTextEditingController.text.trim(),
        offset: 1,
        isUpdate: true);
  }

  /// Goes to a neighbour of the category, with nothing written and nothing narrowed.
  void _choose(ProductController productController, int? id) {
    searchTextEditingController.clear();
    _clearFilters();
    if (id == null || productController.selectedCategoryId == id) return;
    debounceHelper.run(() {
      productController.updateSelectedCategoryId(id: id);
      _getProducts(id);
    });
  }

  final DebounceHelper debounceHelper = DebounceHelper(milliseconds: 500);

  CategoryModel? get _categoryContext =>
      widget.categoryModel ?? _resolvedCategory;
  SubCategory? get _subContext => widget.subCategory ?? _resolvedSub;

  void _initializeCategoryList(String categoryName) {
    subCategoryList = [];
    subSubCategoryList = [];

    final subContext = _subContext;
    final categoryContext = _categoryContext;

    if ((subContext?.subSubCategories?.isNotEmpty ?? false) &&
        widget.id != null) {
      subSubCategoryList =
          subContext?.subSubCategories?.map((element) => element).toList() ??
              [];
      subSubCategoryList?.insert(
          0,
          SubSubCategory(
            name: categoryName,
            id: subContext?.id,
            totalProductCount: subContext?.totalProductCount,
          ));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        int index = subSubCategoryList!.indexWhere((category) =>
            category.id ==
            (Provider.of<ProductController>(context, listen: false)
                    .selectedCategoryId ??
                widget.id));
        if (index != -1) {
          _horizontalScrollToIndex(index);
        }
      });
    } else if ((categoryContext?.subCategories?.isNotEmpty ?? false) &&
        widget.id != null) {
      subCategoryList =
          categoryContext?.subCategories?.map((element) => element).toList() ??
              [];
      subCategoryList?.insert(
          0,
          SubCategory(
            name: categoryName,
            id: categoryContext?.id,
            totalProductCount: categoryContext?.totalProductCount,
          ));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        int index = subCategoryList!.indexWhere((category) =>
            category.id ==
            (Provider.of<ProductController>(context, listen: false)
                    .selectedCategoryId ??
                widget.id));
        if (index != -1) {
          _horizontalScrollToIndex(index);
        }
      });
    }
  }

  /// A category opened by id alone finds its own family in the category tree.
  ///
  /// Every entry point that only knows an id — a banner tap, a theme section's link, a deep
  /// link, search — used to land on an isolated page: no siblings, no children, no way back up.
  /// The tree the app already fetches holds the whole hierarchy; this looks the id up at any
  /// depth and rebuilds the same context a caller from the category browser would have passed.
  Future<void> _hydrateHierarchy() async {
    if (widget.isBrand || widget.id == null) return;

    final categoryController =
        Provider.of<CategoryController>(context, listen: false);
    if (categoryController.categoryList.isEmpty) {
      await categoryController.getCategoryList(false);
      if (!mounted) return;
    }

    CategoryModel? topContext;
    SubCategory? subContext;
    List<_TrailStop> trail = const [];

    for (final top in categoryController.categoryList) {
      if (top.id == widget.id) {
        topContext = top;
        break;
      }
      for (final sub in top.subCategories ?? const <SubCategory>[]) {
        if (sub.id == widget.id) {
          // A middle category with children opens onto THEM; a leaf keeps its siblings.
          if (sub.subSubCategories?.isNotEmpty ?? false) {
            subContext = sub;
          } else {
            topContext = top;
          }
          trail = [_TrailStop(top.name, top.id, top)];
          break;
        }
        for (final subSub
            in sub.subSubCategories ?? const <SubSubCategory>[]) {
          if (subSub.id == widget.id) {
            subContext = sub;
            trail = [
              _TrailStop(top.name, top.id, top),
              _TrailStop(sub.name, sub.id, null, sub: sub),
            ];
            break;
          }
        }
        if (subContext != null || topContext != null) break;
      }
      if (subContext != null || topContext != null) break;
    }

    if (topContext == null && subContext == null && trail.isEmpty) return;
    if (!mounted) return;

    setState(() {
      _resolvedCategory = topContext;
      _resolvedSub = subContext;
      _trail = trail;
      _initializeCategoryList(getTranslated('all_products', context)!);
    });
  }

  void _horizontalScrollToIndex(int index) {
    if (index > 1) {
      _categoryScrollController.animateTo(
        index * 100,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _getProducts(int? id) async {
    await Provider.of<ProductController>(context, listen: false)
        .initBrandOrCategoryProductList(
            isBrand: widget.isBrand, id: id, offset: 1, isUpdate: false);
  }


  @override
  void initState() {

    final ProductController productController =
        Provider.of<ProductController>(context, listen: false);

    productController.setCategorySearchProductText('', isUpdate: false);

    if (widget.id != null) {
      productController.updateSelectedCategoryId(
          id: widget.id!, isUpdate: false);
    }
    _getProducts(widget.id);

    _initializeCategoryList(getTranslated('all_products', Get.context!)!);
    _hydrateHierarchy();
    super.initState();
  }

  @override
  void dispose() {
    searchTextEditingController.dispose();
    _scrollController.dispose();
    _categoryScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productController = context.watch<ProductController>();
    final model = _filtered
        ? _filterResults
        : productController.brandOrCategoryProductList;
    final banner = widget.bannerImageUrl;
    final hasBanner = banner != null &&
        banner.trim().isNotEmpty &&
        banner.toLowerCase() != 'null';

    return LavkooPage(
      title: widget.name ?? '',
      subtitle: model?.totalSize == null
          ? null
          : '${model!.totalSize} ${getTranslated('products', context)}',
      controller: _scrollController,
      slivers: [
        if (_trail.isNotEmpty) SliverToBoxAdapter(child: _trailRow()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: LavkooSearchField(
              controller: searchTextEditingController,
              hint:
                  '${getTranslated('search_in', context)} ${widget.name ?? ''}…',
              onChanged: productController.setCategorySearchProductText,
              onClear: () {
                productController.setCategorySearchProductText('');
                _search(productController);
              },
              onSearch: (_) => _search(productController),
            ),
          ),
        ),
        // The hero belongs to the category being LOOKED at: a neighbour that is chosen shows its own banner, and the caller's picture only
        // stands in until that answer arrives.
        if (!widget.isBrand)
          SliverToBoxAdapter(
            child: CategoryHeroWidget(
                categoryId: productController.selectedCategoryId ?? widget.id,
                categoryName: widget.name,
                initialImage: hasBanner ? banner : null),
          )
        else if (hasBanner || (widget.image ?? '').isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _BrandFace(
                  picture: hasBanner ? banner : widget.image!,
                  isLogo: !hasBanner),
            ),
          ),
        LavkooPinned(child: _narrowRow(productController)),
        if (_priceMin != null || _priceMax != null || _sortText != null)
          SliverToBoxAdapter(child: _narrowedBy()),
        const SliverToBoxAdapter(child: _FlashStrip()),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ..._products(productController, model),
      ],
    );
  }

  /// Where this category lives: "Beauty / Skin Care" over Cleansers. Each of them is a real page, so a shopper who arrived from a banner can
  /// climb the tree.
  Widget _trailRow() {
    final palette = LavkooLook.of(context).palette;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for (final stop in _trail) ...[
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => RouterHelper.getBrandCategoryRoute(
                action: RouteAction.push,
                isBrand: false,
                id: stop.id,
                name: stop.name,
                categoryModel: stop.category,
                subCategory: stop.sub,
                isAllProduct: stop.category != null),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(stop.name ?? '',
                  style: textMedium.copyWith(
                      fontSize: 13, color: palette.mutedText)),
            ),
          ),
          Icon(forwardChevron(context), size: 11, color: palette.mutedText),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(widget.name ?? '',
              style: textBold.copyWith(fontSize: 13, color: palette.text)),
        ),
      ]),
    );
  }

  /// The way to order and to narrow, then the neighbours of the category with how many products each has.
  Widget _narrowRow(ProductController productController) {
    final palette = LavkooLook.of(context).palette;
    final neighbours = [
      if (!widget.isBrand)
        for (final one in subCategoryList ?? const <SubCategory>[])
          (one.id, one.name, one.totalProductCount),
      if (!widget.isBrand)
        for (final one in subSubCategoryList ?? const <SubSubCategory>[])
        (one.id, one.name, one.totalProductCount),
    ];

    return ListView(
      controller: _categoryScrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      children: [
        LavkooChip(
          getTranslated('sort_and_filter', context)!,
          isOn: _filtered,
          leading: Icon(Icons.tune_rounded,
              size: 18, color: _filtered ? palette.onPrimary : palette.primary),
          onTap: _openFilterSheet,
        ),
        if (neighbours.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: VerticalDivider(width: 1, color: palette.border),
          ),
        for (final (index, (id, name, count)) in neighbours.indexed)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LavkooChip(
              [
                index == 0 ? getTranslated('all', context) ?? name : name,
                if (count != null) '($count)',
              ].join(' '),
              isOn: id == productController.selectedCategoryId,
              onTap: () => _choose(productController, id),
            ),
          ),
      ],
    );
  }

  /// What the list was narrowed by; each goes away with a touch.
  Widget _narrowedBy() {
    final palette = LavkooLook.of(context).palette;
    Widget chip(String label, VoidCallback onRemove) => LavkooChip(label,
        isOn: false,
        leading: Icon(Icons.close_rounded, size: 17, color: palette.mutedText),
        onTap: () {
          setState(onRemove);
          if (_filtered) {
            _applyFilters();
          } else {
            _clearFilters();
          }
        });

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        if (_priceMin != null || _priceMax != null)
          chip(
              '${getTranslated('price', context)}: \u2066${_priceMin ?? '0'}–${_priceMax ?? '∞'}\u2069',
              () {
            _priceMin = null;
            _priceMax = null;
          }),
        if (_sortText != null)
          chip(
              getTranslated(sortKeys[sortValues.indexOf(_sortText!)], context)!,
              () => _sortText = null),
      ]),
    );
  }

  List<Widget> _products(
      ProductController productController, ProductModel? model) {
    if (_filtered && !_filterLoading && model == null) {
      // A request that failed leaves nothing behind: the way back is offered rather than a shimmer for ever.
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(60, 40, 60, 0),
            child: CustomButton(
                isBorder: true,
                buttonText: getTranslated('retry', context),
                onTap: _applyFilters),
          ),
        ),
      ];
    }
    if (model == null) {
      return const [
        SliverToBoxAdapter(
            child: ProductShimmer(isHomePage: false, isEnabled: true)),
      ];
    }
    final products = model.products ?? const <Product>[];
    if (products.isEmpty) {
      return const [
        SliverFillRemaining(hasScrollBody: false, child: _NothingHere()),
      ];
    }

    return [
      LavkooPager(
        // Another category or another filter is another list.
        key: ValueKey((_filterToken, productController.selectedCategoryId)),
        controller: _scrollController,
        limit: _filtered ? 20 : model.limit,
        totalSize: model.totalSize,
        offset: model.offset,
        onPaginate: (offset) => _filtered
            ? _nextFiltered(productController, products.length, offset)
            : _next(productController, offset),
        sliver: LavkooProducts(products: products),
      ),
    ];
  }

  Future<bool> _nextFiltered(
      ProductController productController, int before, int offset) async {
    final searchProvider = context.read<SearchProductController>();
    final int? id = productController.selectedCategoryId ?? widget.id;
    final Object token = _filterToken;
    await searchProvider.searchProduct(
        query: searchTextEditingController.text.trim(),
        updateSearchField: false,
        categoryIds: widget.isBrand ? null : '[$id]',
        brandIds: widget.isBrand ? '[$id]' : null,
        sort: _sortText ?? 'default',
        priceMin: _priceMin ?? '',
        priceMax: _priceMax ?? '',
        offset: offset);
    // The filter changed while this part was in flight: its products belong to a question nobody is asking.
    if (!mounted || token != _filterToken) return false;
    final ProductModel? page = searchProvider.searchedProduct;
    final bool grew = (page?.products?.length ?? 0) > before;
    if (grew) setState(() => _filterResults = page);

    return grew;
  }

  Future<bool> _next(ProductController productController, int offset) async {
    // The next part belongs to the category the shopper is LOOKING at, which after a step to a neighbour is not the one this page opened with.
    final int before =
        productController.brandOrCategoryProductList?.products?.length ?? 0;
    await productController.initBrandOrCategoryProductList(
        isBrand: widget.isBrand,
        id: productController.selectedCategoryId ?? widget.id,
        offset: offset,
        searchProduct: searchTextEditingController.text);

    // The part either arrived or it did not; the list's own length is the only honest answer.
    return (productController.brandOrCategoryProductList?.products?.length ??
            0) >
        before;
  }
}

/// A brand by its own banner, or by its mark on a quiet ground when it has none.
class _BrandFace extends StatelessWidget {
  const _BrandFace({required this.picture, required this.isLogo});

  final String picture;
  final bool isLogo;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ClipRRect(
      borderRadius: look.cardCorners,
      child: isLogo
          ? Container(
              height: 116,
              color: look.palette.surfaceAlt,
              padding: const EdgeInsets.all(20),
              child: CustomImageWidget(image: picture, fit: BoxFit.contain))
          : CustomImageWidget(
              image: picture,
              width: double.infinity,
              fit: BoxFit.fitWidth,
              meanwhile: AspectRatio(
                  aspectRatio: 2.2,
                  child: ColoredBox(color: look.palette.surfaceAlt))),
    );
  }
}

/// Shown only while a real campaign runs, with its true remainder, on the way to its page.
class _FlashStrip extends StatelessWidget {
  const _FlashStrip();

  @override
  Widget build(BuildContext context) {
    final deal = context.watch<FlashDealController>();
    final left = deal.duration ?? Duration.zero;
    if (deal.flashDeal == null || left <= Duration.zero) {
      return const SizedBox.shrink();
    }
    final look = LavkooLook.of(context);
    final palette = look.palette;
    String two(int part) => part.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: palette.accent,
        borderRadius: look.innerCorners,
        child: InkWell(
          borderRadius: look.innerCorners,
          onTap: () => RouterHelper.getFlashDealScreenViewRoute(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(Icons.bolt_rounded, color: palette.onAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    deal.flashDeal?.title ??
                        getTranslated('flash_deal', context) ??
                        '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textBold.copyWith(
                        fontSize: 14.5, color: palette.onAccent)),
              ),
              const SizedBox(width: 10),
              Text(
                  '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                  textDirection: TextDirection.ltr,
                  semanticsLabel: getTranslated('ends_in', context),
                  style: tajawalHeavy.copyWith(
                      fontSize: 16,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: palette.onAccent)),
              const SizedBox(width: 8),
              Icon(forwardChevron(context), size: 14, color: palette.onAccent),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NothingHere extends StatelessWidget {
  const _NothingHere();

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Lottie.asset('assets/lottie/no_result.json',
            controller: LavkooMotion.stillFrame(context),
            width: 160,
            height: 160),
        const SizedBox(height: 16),
        Text(getTranslated('no_product_found', context)!,
            textAlign: TextAlign.center,
            style: tajawalHeavy.copyWith(fontSize: 18, color: palette.text)),
        const SizedBox(height: 6),
        Text(getTranslated('no_product_found_here', context)!,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.6, color: palette.mutedText)),
      ]),
    );
  }
}

/// What was asked of the list: its order and the prices it stays between.
typedef _Filter = ({String? sort, String? from, String? to});

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({this.sort, this.from, this.to});

  final String? sort;
  final String? from;
  final String? to;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _from = TextEditingController(text: widget.from ?? '');
  late final _to = TextEditingController(text: widget.to ?? '');
  late String? _sort = widget.sort;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  static String? _written(TextEditingController controller) =>
      controller.text.trim().isEmpty ? null : controller.text.trim();

  @override
  Widget build(BuildContext context) {
    const keys = _BrandAndCategoryProductScreenState.sortKeys;
    const values = _BrandAndCategoryProductScreenState.sortValues;

    return LavkooSheet(
      title: getTranslated('sort_and_filter', context),
      action: CustomButton(
        buttonText: getTranslated('apply', context),
        onTap: () => Navigator.pop<_Filter>(
            context, (sort: _sort, from: _written(_from), to: _written(_to))),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooHeading(getTranslated('sort_by', context)!),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (index, key) in keys.indexed)
              LavkooChip(getTranslated(key, context)!,
                  isOn: _sort == values[index],
                  onTap: () => setState(() => _sort =
                      _sort == values[index] ? null : values[index])),
          ]),
        ),
        const SizedBox(height: 10),
        LavkooHeading(getTranslated('price', context)!),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(children: [
            for (final (label, controller) in [
              ('min_price', _from),
              ('max_price', _to),
            ]) ...[
              if (controller == _to) const SizedBox(width: 12),
              Expanded(
                child: CustomTextFieldWidget(
                    controller: controller,
                    labelText: getTranslated(label, context),
                    hintText: getTranslated(label, context),
                    inputType: TextInputType.number,
                    isAmount: true),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _TrailStop {
  const _TrailStop(this.name, this.id, this.category, {this.sub});

  final String? name;
  final int? id;
  final CategoryModel? category;
  final SubCategory? sub;
}