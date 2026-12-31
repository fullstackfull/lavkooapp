import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/widgets/brand_sign.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/department_place.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/category/widgets/department_doors.dart';
import 'package:syriapharmacy/features/category/widgets/department_name.dart';
import 'package:syriapharmacy/features/deal/widgets/flash_strip.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/widgets/search_ideas.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Everything the shop has of one brand, under the sign of the brand, or everything in one department, behind its doors.
class BrandAndCategoryProductScreen extends StatefulWidget {
  const BrandAndCategoryProductScreen({
    super.key,
    required this.isBrand,
    required this.id,
    required this.name,
    this.image,
    this.bannerImageUrl,
  });

  final bool isBrand;
  final int? id;

  /// What it is called, for as long as the shop has not said it itself.
  final String? name;

  /// The mark of the brand.
  final String? image;
  final String? bannerImageUrl;

  @override
  State<BrandAndCategoryProductScreen> createState() =>
      _BrandAndCategoryProductScreenState();
}

class _BrandAndCategoryProductScreenState
    extends State<BrandAndCategoryProductScreen> {
  final _written = TextEditingController();
  final _scrolling = ScrollController();
  late final NarrowedProducts _found;

  /// The brand, or the department whose door stands open.
  late int? _id = widget.id;

  @override
  void initState() {
    super.initState();
    _found = NarrowedProducts(_ask,
        storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>())
      ..addListener(_redraw);
    if (_id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _found.askFor();
      final departments = context.read<CategoryController>();
      if (departments.categoryList.isEmpty) departments.getCategoryList(false);
    });
  }

  @override
  void dispose() {
    _written.dispose();
    _scrolling.dispose();
    _found.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  DepartmentPlace? _placeIn(CategoryController departments) =>
      widget.isBrand ? null : DepartmentPlace.of(_id, departments.categoryList);

  /// The list of a department stands as its merchant put it. Only the search of the shop can put it in another order or narrow it.
  Future<ProductModel?> _ask(String words, Narrowing narrowing, int offset) {
    final id = _id!;
    if (narrowing.isNone) {
      return context.read<ProductController>().productsOf(
          isBrand: widget.isBrand, id: id, words: words, offset: offset);
    }

    return context.read<SearchProductController>().productsFor(
          query: words,
          narrowing: _ofThisPage(narrowing),
          offset: offset,
        );
  }

  Narrowing _ofThisPage(Narrowing narrowing) => widget.isBrand
      ? narrowing.ofOneBrand(_id!)
      : narrowing.inside(_placeIn(context.read())?.ids ?? [_id!]);

  void _goThrough(Department door) {
    if (door.id == _id) return;
    _id = door.id;
    _found.askFor();
  }

  static String? _address(String? written) =>
      switch (written?.trim()) { null || '' || 'null' => null, final it => it };

  @override
  Widget build(BuildContext context) {
    final place = _placeIn(context.watch<CategoryController>());
    final maker =
        widget.isBrand ? context.watch<BrandController>().makerOf(_id) : null;
    final name = place?.here.name ?? maker?.name ?? widget.name ?? '';
    final banner = _address(widget.bannerImageUrl);

    return LavkooPage(
      screen: widget.isBrand ? 'shop-brand' : 'shop-category',
      subject: {
        if (_id case final id?)
          widget.isBrand ? 'brand_id' : 'category_id': '$id',
      },
      title: name,
      controller: _scrolling,
      isEmpty: _found.hasCome && _found.products.isEmpty,
      onRefresh: _id == null ? null : _found.askFor,
      field: LavkooSearchField(
        controller: _written,
        hint: '${getTranslated('search_in', context)} $name…',
        onClear: () => _found.askFor(words: ''),
        onSearch: (words) {
          FocusManager.instance.primaryFocus?.unfocus();
          _found.askFor(words: words.trim());
        },
      ),
      slivers: [
        if (widget.isBrand)
          SliverToBoxAdapter(
            child: BrandSign(
                name: name,
                mark: _address(widget.image) ??
                    maker?.displayImageUrl ??
                    maker?.imageFullUrl?.path),
          )
        else ...[
          SliverToBoxAdapter(child: DepartmentName(name, place: place)),
          SliverToBoxAdapter(
            child: CategoryHeroWidget(
                categoryId: _id, categoryName: name, initialImage: banner),
          ),
          if (place != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DepartmentDoors(place: place, onChoose: _goThrough),
              ),
            ),
        ],
        FoundProducts(
          found: _found,
          scrolling: _scrolling,
          name: name,
          offer: (context) => whatThisListOffers(context)
              .within(department: !widget.isBrand, brand: widget.isBrand),
          onQuestions: () => askWhatNarrows(context,
              words: _found.words, narrowing: _ofThisPage(const Narrowing())),
          before: FlashStrip(
              onTap: () => RouterHelper.getFlashDealScreenViewRoute(
                  action: RouteAction.push)),
          nothing: _Nothing(
            _found,
            isBrand: widget.isBrand,
            onEverything: () {
              _written.clear();
              _found.askFor(words: '', narrowing: const Narrowing());
            },
          ),
        ),
      ],
    );
  }
}

/// There is nothing of this brand or in this department, or nothing that answers to what was asked for.
class _Nothing extends StatelessWidget {
  const _Nothing(this.found,
      {required this.isBrand, required this.onEverything});

  final NarrowedProducts found;
  final bool isBrand;
  final VoidCallback onEverything;

  @override
  Widget build(BuildContext context) {
    final words = found.words;
    final isAsked = words.isNotEmpty || !found.narrowing.isNone;

    return Column(children: [
      LavkooEmpty(
        scene: isAsked ? LavkooScene.searchNone : LavkooScene.shelf,
        title: words.isNotEmpty
            ? getTranslated('nothing_called', context)!
                .replaceFirst('{words}', keptApart(words))
            : getTranslated(
                isBrand || isAsked
                    ? 'no_product_found'
                    : 'no_products_in_this_category',
                context)!,
        action: isAsked
            ? CustomButton(
                isBorder: true,
                buttonText: getTranslated('view_all_products', context),
                onTap: onEverything)
            : null,
      ),
      const DepartmentsToLookIn(),
    ]);
  }
}
