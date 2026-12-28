import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/narrowing/found_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/what_the_shop_offers.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/features/shop/domain/models/seller_info_model.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/features/shop/screens/overview_screen.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_category_rail.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_info_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The page of a shop: its front, what it puts forward, and everything it sells.
class TopSellerProductScreen extends StatefulWidget {
  final String? slug;
  final int? sellerId;
  final bool? temporaryClose;
  final bool? vacationStatus;
  final DateTime? vacationEndDate;
  final DateTime? vacationStartDate;
  final VacationDurationType? vacationDurationType;
  final String? name;
  final String? banner;
  final String? image;
  final bool fromMore;
  final int? totalReview;
  final int? totalProduct;
  final String? rating;
  const TopSellerProductScreen({
    super.key,
    this.slug,
    this.sellerId,
    this.temporaryClose,
    this.vacationStatus,
    required this.vacationEndDate,
    required this.vacationStartDate,
    required this.vacationDurationType,
    this.name,
    this.banner,
    this.image,
    this.fromMore = false,
    this.totalReview,
    this.totalProduct,
    this.rating,
  });

  @override
  State<TopSellerProductScreen> createState() => _TopSellerProductScreenState();
}

class _TopSellerProductScreenState extends State<TopSellerProductScreen> {
  static const int _overview = 0;
  static const int _everything = 1;

  final ScrollController _scrolling = ScrollController();
  final TextEditingController _written = TextEditingController();
  final GlobalKey _front = GlobalKey();
  late final NarrowedProducts _found;
  late int _part = widget.fromMore ? _everything : _overview;

  String get _slug => '${widget.slug}';

  @override
  void initState() {
    super.initState();
    _found = NarrowedProducts(
      (words, narrowing, offset) => context
          .read<SellerProductController>()
          .productsOf(_slug,
              words: words, narrowing: narrowing, offset: offset),
      storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>(),
    )..addListener(_redraw);
    context.read<SearchProductController>()
      ..clearSellerAuthorHouse()
      ..getAuthorList(_slug)
      ..getPublishingHouseList(_slug);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.fromMore) _found.askFor();
    });
  }

  /// Another shop may have been opened over this one. What is held then is of that one, and this page asks for its own again.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isSeen = ModalRoute.of(context)?.isCurrent ?? true;
    if (isSeen && context.read<ShopController>().openShop != _slug) _load();
  }

  @override
  void dispose() {
    _found.dispose();
    _scrolling.dispose();
    _written.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  /// What stands first on the page comes first.
  Future<void> _load() async {
    final shops = context.read<ShopController>();
    final goods = context.read<SellerProductController>();
    final departments = context.read<CategoryController>();
    final brands = context.read<BrandController>();
    final coupons = context.read<CouponController>();
    shops
      ..openShop = _slug
      ..setShopName(widget.name, notify: false);

    await Future.wait([
      shops.getSellerInfo(_slug),
      coupons.getSellerWiseCouponList(_slug, 1),
      departments.getSellerWiseCategoryList(_slug),
    ]);
    if (!mounted) return;
    await Future.wait([
      shops.getClearanceShopProductList('clearance_sale', '1', _slug),
      goods.getSellerWiseBestSellingProductList(_slug, 1),
      goods.getSellerWiseFeaturedProductList(_slug, 1),
    ]);
    if (!mounted) return;
    await Future.wait([
      goods.getSellerWiseRecommendedProductList(_slug, 1),
      brands.getSellerWiseBrandList(_slug),
    ]);
  }

  /// Leaves nothing of this shop behind for the next one.
  void _forget() {
    context.read<SellerProductController>().clearSellerProducts();
    context.read<ShopController>().nullShopInfoModel();
  }

  void _search(String words) {
    if (words.trim().isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_somethings', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    _found.askFor(words: words.trim());
  }

  /// The list of everything is asked for when it is first looked at.
  void _show(int part) {
    setState(() => _part = part);
    if (part == _everything && !_found.isAsked) _found.askFor();
    // The other part begins at its beginning, right under the front.
    final front = _front.currentContext?.size?.height ?? 0;
    if (_scrolling.hasClients) {
      _scrolling.jumpTo(math.min(_scrolling.offset, front));
    }
  }

  void _walkInto(CategoryModel department) {
    _found.askFor(
        narrowing: _isIn(department)
            ? const Narrowing()
            : const Narrowing().turning(department));
    _show(_everything);
  }

  bool _isIn(CategoryModel department) =>
      _found.narrowing.categories.any((one) => one.id == department.id);

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>();
    final info = shops.sellerInfoModel;
    final shop = info?.seller?.shop;
    final isUnknown = widget.sellerId == null && info == null;
    final isOwn = widget.sellerId == 0;
    final name = widget.name ?? (info == null ? '' : _nameOf(info));
    final sellerId = _sellerOf(info);
    final banner = widget.banner ?? shop?.bannerFullUrl?.path ?? '';
    final picture = widget.image ?? shop?.imageFullUrl?.path ?? '';
    final isClosed = widget.temporaryClose ?? shop?.temporaryClose ?? false;
    final comesBack = shop?.vacationEndDate ?? widget.vacationEndDate;
    final kindOfHoliday =
        shop?.vacationDurationType ?? widget.vacationDurationType;
    final isAway = ShopHelper.isVacationActive(context,
        startDate: shop?.vacationStartDate ?? widget.vacationStartDate,
        endDate: comesBack,
        vacationDurationType: kindOfHoliday,
        vacationStatus: shop?.vacationStatus ?? widget.vacationStatus,
        isInHouseSeller: isOwn);

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, _) {
        _forget();
        if (widget.sellerId == null) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      },
      child: LavkooPage(
        screen: 'shop-vendor',
        title: name,
        beginsWithItsName: true,
        controller: _scrolling,
        actions: [
          LavkooRoundButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: getTranslated('chat', context)!,
            onTap: () => ShopInfoWidget.talk(context,
                sellerId: sellerId,
                slug: widget.slug,
                name: name,
                picture: picture,
                isClosed: isClosed,
                isAway: isAway,
                onLoginSuccess: () => RouterHelper.getTopSellerRoute(
                    action: RouteAction.pushReplacement,
                    slug: widget.slug,
                    sellerId: sellerId ?? 0,
                    temporaryClose: isClosed,
                    vacationStatus: isAway,
                    vacationEndDate:
                        widget.vacationEndDate ?? shop?.vacationEndDate,
                    vacationStartDate:
                        widget.vacationStartDate ?? shop?.vacationStartDate,
                    vacationDurationType: widget.vacationDurationType ??
                        shop?.vacationDurationType,
                    name: name,
                    banner: banner,
                    image: picture,
                    fromMore: widget.fromMore,
                    totalReview: widget.totalReview ?? info?.totalReview,
                    totalProduct: widget.totalProduct ?? info?.totalProduct)),
          ),
        ],
        onRefresh: _load,
        slivers: [
          SliverToBoxAdapter(
            key: _front,
            child: isUnknown
                ? const _ShopOnItsWay()
                : ShopInfoWidget(
                    name: name,
                    shut: ShopHelper.shutWords(context,
                        isClosed: isClosed,
                        isAway: isAway,
                        until: comesBack,
                        vacationDurationType: kindOfHoliday,
                        isInHouseSeller: isOwn),
                    sellerId: sellerId,
                    banner: banner,
                    shopImage: picture,
                    totalReview: widget.totalReview,
                    totalProduct: widget.totalProduct,
                    rating: widget.rating),
          ),
          if (!isUnknown) ..._parts(),
        ],
      ),
    );
  }

  /// What the shop puts forward, or everything it sells, and the way from one to the other.
  List<Widget> _parts() => [
        LavkooPinned(
          height: 68,
          child: LavkooSegments(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            labels: [
              getTranslated('overview', context)!,
              getTranslated('all_products', context)!,
            ],
            index: _part,
            onSelect: _show,
          ),
        ),
        if (_part == _overview)
          ShopOverviewScreen(
              slug: _slug,
              scrollController: _scrolling,
              aisles: ShopCategoryRail(isIn: _isIn, onWalk: _walkInto),
              sellerNavigationModel: _thisShop)
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: LavkooSearchField(
                  controller: _written,
                  hint: getTranslated('search_hint', context)!,
                  onClear: () => _found.askFor(words: ''),
                  onSearch: _search),
            ),
          ),
          FoundProducts(
            found: _found,
            scrolling: _scrolling,
            offer: whatASellerOffers,
            nothing: _Nothing(found: _found, onClear: _askForAll),
            list: (products) => LavkooProducts(products: products, card: _card),
          ),
        ],
      ];

  /// The platform's own shop is answered without a seller.
  String _nameOf(SellerInfoModel info) => info.seller != null
      ? info.seller!.shop?.name ?? ''
      : context.read<SplashController>().configModel?.inHouseShop?.name ?? '';

  void _askForAll() {
    _written.clear();
    _found.askFor(words: '', narrowing: const Narrowing());
  }

  Widget _card(Product product) => ProductWidget(
      productModel: product,
      productNameLine: 2,
      sellerNavigationModel: _thisShop);

  /// The shop knows its seller. What the way here handed over stands in for it until the shop has answered.
  int? _sellerOf(SellerInfoModel? info) =>
      info?.seller?.shop?.sellerId ?? widget.sellerId;

  /// Leads back to this page from a sign-in that began on it.
  SellerNavigationModel get _thisShop => SellerNavigationModel(
      slug: widget.slug,
      sellerId: _sellerOf(context.read<ShopController>().sellerInfoModel) ?? 0,
      banner: widget.banner ?? '',
      temporaryClose: widget.temporaryClose ?? false,
      totalReview: widget.totalReview,
      totalProduct: widget.totalProduct,
      rating: widget.rating,
      fromMore: widget.fromMore,
      vacationDurationType: widget.vacationDurationType,
      vacationEndDate: widget.vacationEndDate,
      vacationStartDate: widget.vacationStartDate,
      vacationStatus: widget.vacationStatus,
      name: widget.name,
      image: widget.image);
}

/// Of a shop opened by a link nothing is known before it is answered.
class _ShopOnItsWay extends StatelessWidget {
  const _ShopOnItsWay();

  @override
  Widget build(BuildContext context) => const LavkooIfReached(
        child: Column(children: [
          LavkooSkeleton(count: 1, height: 250),
          ProductShimmer(),
        ]),
      );
}

/// The shop has nothing that was asked for, or nothing at all.
class _Nothing extends StatelessWidget {
  const _Nothing({required this.found, required this.onClear});

  final NarrowedProducts found;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final wasLookedFor = found.words.isNotEmpty || !found.narrowing.isNone;

    return LavkooEmpty(
      scene: wasLookedFor ? LavkooScene.searchNone : LavkooScene.shelf,
      title: getTranslated(
          wasLookedFor ? 'no_product_found' : 'this_shop_has_none', context)!,
      action: wasLookedFor
          ? CustomButton(
              isBorder: true,
              buttonText: getTranslated('view_all_products', context),
              onTap: onClear)
          : null,
    );
  }
}
