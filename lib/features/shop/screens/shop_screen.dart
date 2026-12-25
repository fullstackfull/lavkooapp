import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/product_filter_dialog_widget.dart';
import 'package:syriapharmacy/features/shop/screens/overview_screen.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_info_widget.dart';
import 'package:provider/provider.dart';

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
  final ScrollController _scrollController = ScrollController();
  TextEditingController searchController = TextEditingController();
  bool vacationIsOn = false;

  void _load() async {
    await Provider.of<ShopController>(Get.context!, listen: false)
        .getClearanceShopProductList(
            'clearance_sale', '1', widget.slug.toString());
    await Provider.of<SellerProductController>(Get.context!, listen: false)
        .getSellerProductList(widget.slug.toString(), 1, "");
    await Provider.of<ShopController>(Get.context!, listen: false)
        .getSellerInfo(widget.slug.toString());
    await Provider.of<SellerProductController>(Get.context!, listen: false)
        .getSellerWiseBestSellingProductList(widget.slug.toString(), 1);
    await Provider.of<SellerProductController>(Get.context!, listen: false)
        .getSellerWiseFeaturedProductList(widget.slug.toString(), 1);
    await Provider.of<SellerProductController>(Get.context!, listen: false)
        .getSellerWiseRecommendedProductList(widget.slug.toString(), 1);
    await Provider.of<CouponController>(Get.context!, listen: false)
        .getSellerWiseCouponList(widget.slug!, 1);
    await Provider.of<CategoryController>(Get.context!, listen: false)
        .getSellerWiseCategoryList(widget.slug!);
    await Provider.of<BrandController>(Get.context!, listen: false)
        .getSellerWiseBrandList(widget.slug!);
  }

  @override
  void initState() {
    super.initState();
    vacationIsOn = ShopHelper.isVacationActive(
      context,
      startDate: widget.vacationStartDate,
      endDate: widget.vacationEndDate,
      vacationDurationType: widget.vacationDurationType,
      vacationStatus: widget.vacationStatus,
      isInHouseSeller: widget.sellerId == 0,
    );

    if (widget.fromMore) {
      Provider.of<ShopController>(context, listen: false)
          .setMenuItemIndex(1, notify: false);
    } else {
      Provider.of<ShopController>(context, listen: false)
          .setMenuItemIndex(0, notify: false);
    }

    searchController.clear();
    _load();
    Provider.of<SearchProductController>(context, listen: false)
        .clearSellerAuthorHouse();
    Provider.of<SearchProductController>(context, listen: false)
        .getAuthorList(widget.slug);
    Provider.of<SearchProductController>(context, listen: false)
        .getPublishingHouseList(widget.slug);
    Provider.of<SearchProductController>(context, listen: false)
        .setProductTypeIndex(0, false);
    Provider.of<ShopController>(context, listen: false)
        .setShopName(widget.name, notify: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  /// Leaves nothing of this shop behind for the next one.
  void _forget() {
    context.read<SellerProductController>().clearSellerProducts();
    context
        .read<CategoryController>()
        .onUpdateFilteredCategoryList(isSeller: false);
    context.read<BrandController>().onUpdateFiltererBrandList(isSeller: false);
    context.read<ShopController>().nullShopInfoModel();
    context.read<CategoryController>().uncheckSellerCategoryList();
    context.read<BrandController>().uncheckSellerBrandList();
  }

  void _search(SellerProductController products) {
    final written = searchController.text.trim();
    if (written.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_somethings', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    products.getSellerProductList(widget.slug!, 1, '', search: written);
  }

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>();
    final products = context.watch<SellerProductController>();
    final info = shops.sellerInfoModel;
    final shop = info?.seller?.shop;
    final isOverview = shops.shopMenuIndex == 0;
    vacationIsOn = ShopHelper.isVacationActive(context,
        startDate: shop?.vacationStartDate,
        endDate: shop?.vacationEndDate,
        vacationDurationType: shop?.vacationDurationType,
        vacationStatus: shop?.vacationStatus,
        isInHouseSeller: widget.sellerId == 0);
    final name = widget.name ??
        (info?.seller != null
            ? shop?.name ?? ''
            : context.read<SplashController>().configModel?.inHouseShop?.name ??
                '');
    final sellerId = widget.sellerId ?? shop?.sellerId;
    final banner = widget.banner ?? shop?.bannerFullUrl?.path ?? '';
    final picture = widget.image ?? shop?.imageFullUrl?.path ?? '';
    final isClosed = widget.temporaryClose ?? shop?.temporaryClose ?? false;
    final model = SellerNavigationModel(
        slug: widget.slug,
        sellerId: widget.sellerId ?? 0,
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
        controller: _scrollController,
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
                isAway: vacationIsOn,
                onLoginSuccess: () => RouterHelper.getTopSellerRoute(
                    action: RouteAction.pushReplacement,
                    slug: widget.slug,
                    sellerId: sellerId ?? 0,
                    temporaryClose: isClosed,
                    vacationStatus: vacationIsOn,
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
        slivers: [
          SliverToBoxAdapter(
            child: widget.sellerId == null && info == null
                ? const LavkooSkeleton(count: 1, height: 190)
                : ShopInfoWidget(
                    vacationIsOn: vacationIsOn,
                    sellerId: sellerId,
                    banner: banner,
                    shopImage: picture,
                    temporaryClose: isClosed,
                    totalReview: widget.totalReview,
                    totalProduct: widget.totalProduct,
                    rating:
                        widget.rating ?? info?.seller?.totalRating?.toString()),
          ),
          LavkooPinned(
            height: 68,
            child: LavkooSegments(
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              labels: [
                getTranslated('overview', context)!,
                getTranslated('all_products', context)!,
              ],
              index: shops.shopMenuIndex,
              onSelect: (index) {
                shops.setMenuItemIndex(index);
                searchController.clear();
                if (index == 0) products.setFilterApply(false);
              },
            ),
          ),
          if (isOverview)
            ShopOverviewScreen(
                slug: widget.slug!,
                scrollController: _scrollController,
                onBrowseProducts: () => shops.setMenuItemIndex(1),
                sellerNavigationModel: model)
          else
            ..._products(products, model),
        ],
      ),
    );
  }

  List<Widget> _products(
      SellerProductController products, SellerNavigationModel model) {
    final listed = products.sellerProduct;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(children: [
            Expanded(
              child: LavkooSearchField(
                controller: searchController,
                hint: getTranslated('search_hint', context)!,
                onClear: () =>
                    products.getSellerProductList(widget.slug!, 1, ''),
                onSearch: (_) => _search(products),
              ),
            ),
            const SizedBox(width: 4),
            LavkooRoundButton(
              icon: Icons.tune_rounded,
              label: getTranslated('filter', context)!,
              isOn: products.isFilterApply,
              onTap: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => ProductFilterDialog(slug: widget.slug!)),
            ),
          ]),
        ),
      ),
      if (listed == null)
        const SliverToBoxAdapter(
            child: ProductShimmer(isEnabled: true, isHomePage: false))
      else if (listed.products?.isEmpty ?? true)
        const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(isNoInternet: false))
      else
        LavkooPager(
          key: const ValueKey('listed'),
          controller: _scrollController,
          totalSize: listed.totalSize,
          offset: listed.offset,
          limit: listed.limit,
          onPaginate: (offset) => products
              .getSellerProductList(widget.slug!, offset, '', reload: false),
          sliver: LavkooProducts(
            products: listed.products!,
            card: (product) => ProductWidget(
                productModel: product,
                productNameLine: 2,
                sellerNavigationModel: model),
          ),
        ),
    ];
  }
}
