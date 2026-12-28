import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/order/widgets/order_again_card.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/category/domain/models/find_what_you_need.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/deal_panel.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';
import 'package:syriapharmacy/features/banner/widgets/single_banner_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart'
    hide Product;
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/shop/domain/models/more_store_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';

/// One part of the home page: what it holds and, where there is more of it, the way there. Without anything to hold it takes no room.
class HomePart extends StatelessWidget {
  const HomePart(
      {super.key, required this.title, required this.child, this.onAll});

  final String title;
  final Widget child;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 34),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooHeading(getTranslated(title, context) ?? title,
              padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 8, 8),
              trailing: onAll == null ? null : LavkooAll(onTap: onAll!)),
          child,
        ]),
      );
}

/// Products beside each other. While they are not known yet the row keeps their place; when there are none it is not there.
class HomeRail extends StatelessWidget {
  const HomeRail(
      {super.key, required this.title, required this.products, this.onAll});

  final String title;
  final List<Product>? products;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => switch (products) {
        null => const Padding(
            padding: EdgeInsets.only(top: 34), child: ProductRailShimmer()),
        [] => const SizedBox.shrink(),
        final some => HomePart(
            title: title, onAll: onAll, child: LavkooRail(products: some)),
      };
}

/// What the shop has to say to everybody today, in the colours it chose, until it is waved away.
class HomeAnnouncement extends StatelessWidget {
  const HomeAnnouncement({super.key});

  static Color? _color(String? hex) {
    final digits = hex?.replaceAll('#', '') ?? '';
    final value = int.tryParse(digits, radix: 16);
    if (value == null) return null;
    return Color(digits.length == 6 ? 0xff000000 | value : value);
  }

  @override
  Widget build(BuildContext context) {
    final splash = context.watch<SplashController>();
    final announcement = splash.configModel?.announcement;
    final words = announcement?.announcement?.trim() ?? '';
    if (announcement?.status != '1' || words.isEmpty || !splash.onOff) {
      return const SizedBox.shrink();
    }
    final palette = LavkooLook.of(context).palette;
    final ground = _color(announcement?.color) ?? palette.accent;
    final ink = _color(announcement?.textColor) ?? palette.onAccent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Material(
        color: ground,
        borderRadius: LavkooLook.of(context).innerCorners,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16),
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(words,
                    style: textMedium.copyWith(
                        fontSize: 13.5, height: 1.5, color: ink)),
              ),
            ),
            IconButton(
                tooltip: getTranslated('close', context),
                onPressed: () => context
                    .read<SplashController>()
                    .changeAnnouncementOnOff(false),
                icon: Icon(Icons.close_rounded, size: 18, color: ink)),
          ]),
        ),
      ),
    );
  }
}

/// A picture of the shop, and where it leads.
class HomeBanner extends StatelessWidget {
  const HomeBanner(this.banner, {super.key, this.ratio = 2.2});

  final BannerModel? banner;

  /// How much wider than high.
  final double ratio;

  @override
  Widget build(BuildContext context) => banner == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 34, 16, 0),
          child: SingleBannersWidget(
              bannerModel: banner,
              height: (MediaQuery.sizeOf(context).width - 32) / ratio),
        );
}

/// The deal that is running: how long it still does, and what is in it.
class HomeFlashDeal extends StatelessWidget {
  const HomeFlashDeal({super.key});

  @override
  Widget build(BuildContext context) {
    final (title, endsAt, products, runs) =
        context.select((FlashDealController deal) => (
              deal.flashDeal?.title,
              deal.endsAt,
              deal.flashDealList,
              deal.flashDeal != null &&
                  (deal.duration ?? Duration.zero) > Duration.zero,
            ));
    if (!runs || products.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 34),
      child: Column(children: [
        DealPanel(
          title: title ?? getTranslated('flash_deal', context) ?? '',
          subtitle: getTranslated(
              'hurry_up_the_offer_is_limited_grab_while_it_lasts', context),
          endsAt: endsAt,
          photos: [
            for (final product in products.take(3))
              if (product.thumbnailFullUrl?.path case final String photo) photo,
          ],
          button: getTranslated('shop_the_deal', context) ?? '',
          onTap: () => RouterHelper.getFlashDealScreenViewRoute(),
        ),
        const SizedBox(height: 14),
        LavkooRail(products: products),
      ]),
    );
  }
}

/// Kinds of things to buy, each with what lies under it.
class HomeFindWhatYouNeed extends StatelessWidget {
  const HomeFindWhatYouNeed({super.key});

  static const double _width = 320;
  static const double _arch = 62;

  @override
  Widget build(BuildContext context) {
    final kinds = context
            .watch<ProductController>()
            .findWhatYouNeedModel
            ?.findWhatYouNeed ??
        const [];
    if (kinds.isEmpty) return const SizedBox.shrink();

    return HomePart(
      title: 'find_what_you_need',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        // The panes of a row are as high as the highest of them.
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, kind) in kinds.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(start: index > 0 ? 12 : 0),
                child: SizedBox(width: _width, child: _pane(context, kind)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _pane(BuildContext context, FindWhatYouNeed kind) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPane(
      onTap: () => RouterHelper.getBrandCategoryRoute(
          action: RouteAction.push,
          isBrand: false,
          id: kind.id,
          name: kind.name,
          bannerImageUrl: kind.bannerFullUrl?.path),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(kind.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textBold.copyWith(fontSize: 17, color: palette.text)),
        Text(countedWords(context, kind.productCount ?? 0, 'items'),
            style:
                textRegular.copyWith(fontSize: 13, color: palette.mutedText)),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (index, under)
              in (kind.childes ?? const <Childes>[]).take(4).indexed)
            Padding(
              padding: EdgeInsetsDirectional.only(start: index > 0 ? 10 : 0),
              child: LavkooArch(
                name: under.name ?? '',
                picture: under.iconFullUrl?.path,
                width: _arch,
                onTap: () => RouterHelper.getBrandCategoryRoute(
                    action: RouteAction.push,
                    isBrand: false,
                    id: under.id,
                    name: under.name),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// The orders that arrived, one touch from being ordered again.
class HomeOrderAgain extends StatelessWidget {
  const HomeOrderAgain({super.key});

  @override
  Widget build(BuildContext context) {
    final orders =
        context.watch<OrderController>().deliveredOrderModel?.orders ??
            const <Orders>[];
    if (orders.isEmpty) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;

    return HomePart(
      title: 'order_again',
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          child: Text(
              getTranslated(
                      'want_to_order_your_usuals_just_reorder_from_your_previous_orders',
                      context) ??
                  '',
              style: textRegular.copyWith(
                  fontSize: 13.5, height: 1.5, color: palette.mutedText)),
        ),
        for (final order in orders.take(2)) OrderAgainCard(order),
      ]),
    );
  }
}

/// The product the shop recommends today, large enough to look at.
class HomeDealOfTheDay extends StatelessWidget {
  const HomeDealOfTheDay({super.key});

  static const double _width = 320;

  @override
  Widget build(BuildContext context) {
    final product = context.watch<ProductController>().recommendedProduct;
    if (product == null || product.id == -1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 34),
      child: DealPanel(
        title: getTranslated('deal_of_the_day', context) ?? '',
        button: getTranslated('grab_this_deal', context) ?? '',
        onTap: () => RouterHelper.getProductDetailsRoute(
            action: RouteAction.push,
            productId: product.id,
            slug: product.slug),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _width),
          child: LayoutBuilder(
            builder: (context, room) => SizedBox(
              height: LavkooProductCard.heightOf(
                  context, LavkooLook.of(context), room.maxWidth,
                  isLarge: true, hasAction: true),
              child: ProductWidget(
                  productModel: product,
                  margin: 0,
                  productNameLine: 2,
                  style: ProductCardStyle.large),
            ),
          ),
        ),
      ),
    );
  }
}

/// The product most people wanted, and by how many.
class HomeMostDemanded extends StatelessWidget {
  const HomeMostDemanded({super.key});

  @override
  Widget build(BuildContext context) {
    final wanted = context.watch<ProductController>().mostDemandedProductModel;
    if (wanted == null) return const SizedBox.shrink();
    final look = LavkooLook.of(context);

    return HomePart(
      title: 'most_demanded_product',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LavkooPane(
          padding: EdgeInsets.zero,
          onTap: () => RouterHelper.getProductDetailsRoute(
              action: RouteAction.push,
              productId: wanted.id,
              slug: wanted.slug),
          child: Column(children: [
            AspectRatio(
              aspectRatio: 2.2,
              child: LavkooWindow(
                outline: RoundOutline(look.cardCorners),
                child:
                    CustomImageWidget(image: wanted.bannerFullUrl?.path ?? ''),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 16),
              child: Row(children: [
                for (final (count, what) in [
                  (wanted.reviewCount, 'review'),
                  (wanted.orderCount, 'order'),
                  (wanted.deliveryCount, 'delivery'),
                  (wanted.wishlistCount, 'wishes'),
                ])
                  Expanded(child: _counted(context, count ?? 0, what)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _counted(BuildContext context, int count, String what) {
    final look = LavkooLook.of(context);

    return MergeSemantics(
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: LavkooCount(
              value: count.toDouble(),
              text: '$count',
              write: (reached) => '${reached.round()}',
              style: look.figure(26)),
        ),
        Text(getTranslated(what, context) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textRegular.copyWith(
                fontSize: 13, color: look.palette.mutedText)),
      ]),
    );
  }
}

/// The best shops, side by side.
class HomeTopShops extends StatelessWidget {
  const HomeTopShops({super.key});

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>().topSellerModel?.sellers;
    if (shops == null || shops.isEmpty) return const SizedBox.shrink();

    return HomePart(
      title: 'top_stores',
      onAll: () => RouterHelper.getAllTopSellerRoute(
          action: RouteAction.push, title: 'top_stores'),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, shop) in shops.indexed)
              SizedBox(
                width: MediaQuery.sizeOf(context).width * .74,
                child: SellerCard(
                    sellerModel: shop,
                    isHomePage: true,
                    index: index,
                    length: shops.length),
              ),
          ]),
        ),
      ),
    );
  }
}

/// More shops, by their marks.
class HomeMoreShops extends StatelessWidget {
  const HomeMoreShops({super.key});

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopController>().moreStoreList;
    if (shops.isEmpty) return const SizedBox.shrink();

    return HomePart(
      title: 'more_store',
      onAll: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => LavkooPage(
                title: getTranslated('other_store', context) ?? '',
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 130,
                          mainAxisExtent: _ShopMark.heightOf(context),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 14),
                      itemCount: shops.length,
                      itemBuilder: (_, index) => _ShopMark(shops[index]),
                    ),
                  ),
                ],
              ))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final shop in shops)
            SizedBox(width: _ShopMark.width, child: _ShopMark(shop)),
        ]),
      ),
    );
  }
}

class _ShopMark extends StatelessWidget {
  const _ShopMark(this.shop);

  final MostPopularStoreModel shop;

  static const double width = 104;
  static const double _face = 78;

  /// The mark, and room under it for a name of two lines and for whether the shop is shut.
  static double heightOf(BuildContext context) =>
      _face + 12 + MediaQuery.textScalerOf(context).scale(13) * 1.35 * 3;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isShut = shop.temporaryClose ?? false;
    final isAway = ShopHelper.isVacationActive(context,
        startDate: shop.vacationStartDate,
        endDate: shop.vacationEndDate,
        vacationDurationType: shop.vacationDurationType,
        vacationStatus: shop.vacationStatus,
        isInHouseSeller: false);

    return LavkooPress(
      outline: RoundOutline.all(_face * .3),
      onTap: () => RouterHelper.getTopSellerRoute(
          action: RouteAction.push,
          slug: shop.slug,
          sellerId: shop.id,
          temporaryClose: isShut,
          vacationStatus: shop.vacationStatus ?? false,
          vacationEndDate: shop.vacationEndDate,
          vacationStartDate: shop.vacationStartDate,
          vacationDurationType: shop.vacationDurationType,
          name: shop.name,
          banner: shop.bannerFullUrl?.path,
          image: shop.imageFullUrl?.path),
      child: Column(children: [
        ShopFace(
            size: _face,
            name: shop.name ?? '',
            picture: shop.imageFullUrl?.path ?? '',
            isShut: isShut || isAway),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(shop.name ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textDirection: directionOf(shop.name ?? ''),
              style: textMedium.copyWith(
                  fontSize: 13, height: 1.35, color: palette.text)),
        ),
        if (isShut || isAway)
          Text(
              getTranslated(
                  isShut ? 'temporary_closed' : 'close_for_now', context)!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textRegular.copyWith(fontSize: 13, color: palette.error)),
      ]),
    );
  }
}

/// The shops the customer bought from, each by something they bought there.
class HomeShopAgain extends StatelessWidget {
  const HomeShopAgain({super.key});

  @override
  Widget build(BuildContext context) {
    final bought =
        context.watch<SellerProductController>().shopAgainFromRecentStoreList;
    if (bought.isEmpty) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;
    final config = context.read<SplashController>().configModel;

    final cards = [
      for (final one in bought)
        LavkooRow(
          title: ((one.isAddedByAdmin ?? false)
                  ? config?.inHouseShop?.name
                  : one.seller?.shop?.name) ??
              '',
          subtitle: PriceConverter.convertPrice(context, one.unitPrice),
          photo: one.thumbnailFullUrl?.path,
          trailing: Text(getTranslated('visit_again', context)!,
              style: textBold.copyWith(fontSize: 13.5, color: palette.primary)),
          onTap: () {
            if (one.isAddedByAdmin ?? false) {
              RouterHelper.getTopSellerRoute(
                  action: RouteAction.push,
                  sellerId: 0,
                  fromMore: true,
                  slug: config?.inHouseShop?.slug,
                  temporaryClose:
                      config?.inhouseTemporaryClose?.status ?? false,
                  vacationStatus: config?.inhouseVacationAdd?.status,
                  vacationEndDate: config?.inhouseVacationAdd?.vacationEndDate,
                  vacationStartDate:
                      config?.inhouseVacationAdd?.vacationStartDate,
                  vacationDurationType:
                      config?.inhouseVacationAdd?.vacationDurationType,
                  name: config?.inHouseShop?.name,
                  banner: config?.inHouseShop?.bannerFullUrl?.path,
                  image: config?.inHouseShop?.imageFullUrl?.path);
              return;
            }
            final shop = one.seller?.shop;
            RouterHelper.getTopSellerRoute(
                action: RouteAction.push,
                slug: shop?.slug,
                sellerId: one.seller?.id,
                temporaryClose: shop?.temporaryClose ?? false,
                vacationStatus: shop?.vacationStatus,
                vacationDurationType: shop?.vacationDurationType,
                name: shop?.name,
                banner: shop?.bannerFullUrl?.path,
                image: shop?.imageFullUrl?.path);
          },
        ),
    ];

    return HomePart(
      title: 'shop_again_from_recent_store',
      onAll: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (context) => LavkooPage(
                title: getTranslated('recent_store', context) ?? '',
                slivers: [
                  SliverToBoxAdapter(child: LavkooRows(children: cards))
                ],
              ))),
      child: LavkooRows(children: cards.take(3).toList()),
    );
  }
}

/// What this customer looks for most.
class HomeMostSearched extends StatelessWidget {
  const HomeMostSearched({super.key});

  @override
  Widget build(BuildContext context) => HomeRail(
        title: 'your_most_searching',
        products:
            context.watch<ProductController>().mostSearchingProduct?.products ??
                const [],
        onAll: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const _MostSearchedScreen())),
      );
}

class _MostSearchedScreen extends StatefulWidget {
  const _MostSearchedScreen();

  @override
  State<_MostSearchedScreen> createState() => _MostSearchedScreenState();
}

class _MostSearchedScreenState extends State<_MostSearchedScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.mostSearchingProduct;

    return LavkooPage(
      title: getTranslated('your_most_searching', context) ?? '',
      controller: _scroll,
      slivers: [
        LavkooPager(
          controller: _scroll,
          onPaginate: (offset) => controller.getMostSearchingProduct(offset),
          totalSize: found?.totalSize,
          offset: found?.offset,
          sliver: LavkooProducts(products: found?.products ?? const []),
        ),
      ],
    );
  }
}

/// The makers, by their marks.
class HomeBrands extends StatelessWidget {
  const HomeBrands({super.key});

  static const double _width = 128;

  @override
  Widget build(BuildContext context) {
    final brands =
        context.watch<BrandController>().brandModel?.brands ?? const [];
    if (brands.isEmpty) return const SizedBox.shrink();
    final shown = brands.take(10).toList();

    return HomePart(
      title: 'brand',
      onAll: () => RouterHelper.getBrandViewRoute(action: RouteAction.push),
      child: SizedBox(
        height: LavkooBrand.heightOf(context, _width,
            names: [for (final brand in shown) brand.name ?? '']),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: shown.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) => SizedBox(
            width: _width,
            child: LavkooBrand(
              name: shown[index].name ?? '',
              mark: shown[index].displayImageUrl,
              onTap: () => RouterHelper.getBrandCategoryRoute(
                  action: RouteAction.push,
                  isBrand: true,
                  id: shown[index].id,
                  name: shown[index].name,
                  image: shown[index].displayImageUrl),
            ),
          ),
        ),
      ),
    );
  }
}

/// The categories the shop put on the home page, each with its picture and its first products.
class HomeCategoryRails extends StatelessWidget {
  const HomeCategoryRails({super.key});

  @override
  Widget build(BuildContext context) {
    final categories =
        context.watch<ProductController>().homeCategoryProductList;

    return SliverList.builder(
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        final banner = category.bannerFullUrl?.path;
        final products = category.products ?? const <Product>[];
        void open() => RouterHelper.getBrandCategoryRoute(
            action: RouteAction.push,
            isBrand: false,
            id: category.id,
            name: category.name,
            bannerImageUrl: banner);

        return HomePart(
          title: category.name ?? '',
          onAll: open,
          child: Column(children: [
            if (banner?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: LavkooPress(
                  onTap: open,
                  outline: RoundOutline(LavkooLook.of(context).cardCorners),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: LavkooWindow(
                      outline: RoundOutline(LavkooLook.of(context).cardCorners),
                      child: CustomImageWidget(image: banner!),
                    ),
                  ),
                ),
              ),
            if (products.isNotEmpty) LavkooRail(products: products),
          ]),
        );
      },
    );
  }
}

/// The pictures at the foot of the page. The first of them stands higher up by itself.
class HomeFootBanners extends StatelessWidget {
  const HomeFootBanners({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BannerController>();
    final banners = (controller.footerBannerList ?? const []).skip(1).toList();
    if (banners.isEmpty) return const SizedBox.shrink();
    if (banners.length == 1) return HomeBanner(banners.single);
    final width = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(children: [
        CarouselSlider(
          options: CarouselOptions(
              height: width * .86 / 2.2,
              viewportFraction: .88,
              autoPlay: LavkooMotion.of(context).allowsAutoplay,
              autoPlayInterval: const Duration(seconds: 6),
              pauseAutoPlayOnTouch: true,
              onPageChanged: (index, _) =>
                  controller.onChangeFooterBannerIndex(index)),
          items: [
            for (final banner in banners)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: SingleBannersWidget(
                    bannerModel: banner, height: width * .86 / 2.2),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ThemeCarouselDots(
            count: banners.length,
            activeIndex: controller.footerBannerIndex ?? 0),
      ]),
    );
  }
}

/// All the products, by what they are known for.
class HomeProductKinds extends StatelessWidget {
  const HomeProductKinds({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for (final (type, name) in const [
          (ProductType.discountedProduct, 'discounted_product'),
          (ProductType.newArrival, 'new_arrival'),
          (ProductType.topProduct, 'top_product'),
          (ProductType.bestSelling, 'best_selling'),
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LavkooChip(getTranslated(name, context) ?? '',
                isOn: controller.productType == type,
                onTap: () => controller.onChangeSelectedProductType(type)),
          ),
      ]),
    );
  }
}
