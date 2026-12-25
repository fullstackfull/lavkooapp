import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';
import 'package:syriapharmacy/features/banner/widgets/single_banner_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/deal/widgets/flash_strip.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart'
    hide Product;
import 'package:syriapharmacy/features/reorder/controllers/re_order_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/shop/domain/models/more_store_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';

/// One part of the home page: what it holds and, where there is more of it, the way there. Without anything to hold it takes no room.
class HomePart extends StatelessWidget {
  const HomePart(
      {super.key, required this.title, required this.child, this.onAll});

  final String title;
  final Widget child;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22),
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
        null => const LavkooSkeleton(count: 1, height: 210),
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
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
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
    final deal = context.watch<FlashDealController>();
    if (deal.flashDeal == null ||
        deal.flashDealList.isEmpty ||
        (deal.duration ?? Duration.zero) <= Duration.zero) {
      return const SizedBox.shrink();
    }

    return HomePart(
      title: 'flash_deal',
      onAll: () => RouterHelper.getFlashDealScreenViewRoute(),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
                getTranslated(
                        'hurry_up_the_offer_is_limited_grab_while_it_lasts',
                        context) ??
                    '',
                style: textRegular.copyWith(
                    fontSize: 13.5,
                    height: 1.5,
                    color: LavkooLook.of(context).palette.mutedText)),
          ),
        ),
        FlashStrip(onTap: () => RouterHelper.getFlashDealScreenViewRoute()),
        const SizedBox(height: 8),
        LavkooRail(products: deal.flashDealList),
      ]),
    );
  }
}

/// Kinds of things to buy, each with what lies under it.
class HomeFindWhatYouNeed extends StatelessWidget {
  const HomeFindWhatYouNeed({super.key});

  @override
  Widget build(BuildContext context) {
    final kinds = context
            .watch<ProductController>()
            .findWhatYouNeedModel
            ?.findWhatYouNeed ??
        const [];
    if (kinds.isEmpty) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;

    return HomePart(
      title: 'find_what_you_need',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final kind in kinds)
            SizedBox(
              width: 296,
              child: LavkooPanel(
                margin: const EdgeInsetsDirectional.only(end: 12, bottom: 4),
                onTap: () => RouterHelper.getBrandCategoryRoute(
                    action: RouteAction.push,
                    isBrand: false,
                    id: kind.id,
                    name: kind.name,
                    bannerImageUrl: kind.bannerFullUrl?.path),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kind.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 16, color: palette.text)),
                      Text(
                          '${kind.productCount ?? 0} ${getTranslated('products', context)}',
                          style: textRegular.copyWith(
                              fontSize: 13, color: palette.mutedText)),
                      const SizedBox(height: 12),
                      Row(children: [
                        for (final under in (kind.childes ?? const []).take(4))
                          Expanded(
                            child: InkWell(
                              onTap: () => RouterHelper.getBrandCategoryRoute(
                                  action: RouteAction.push,
                                  isBrand: false,
                                  id: under.id,
                                  name: under.name),
                              child: Column(children: [
                                ClipRRect(
                                  borderRadius:
                                      LavkooLook.of(context).innerCorners,
                                  child: CustomImageWidget(
                                      image: under.iconFullUrl?.path ?? '',
                                      width: 50,
                                      height: 50),
                                ),
                                const SizedBox(height: 6),
                                Text(under.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textMedium.copyWith(
                                        fontSize: 12, color: palette.text)),
                              ]),
                            ),
                          ),
                      ]),
                    ]),
              ),
            ),
        ]),
      ),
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
        for (final order in orders.take(2)) _Again(order),
      ]),
    );
  }
}

class _Again extends StatelessWidget {
  const _Again(this.order);

  final Orders order;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final things = order.details ?? const [];
    final again = context.watch<ReOrderController>();

    return LavkooPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text('${getTranslated('order', context)} #${order.id}',
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
          ),
          LavkooStatus(getTranslated('delivered', context)!,
              tone: LavkooTone.good),
        ]),
        if (order.createdAt != null)
          Text(DateConverter.dateTimeStringToDateTime(order.createdAt!),
              style: textRegular.copyWith(
                  fontSize: 13, height: 1.7, color: palette.mutedText)),
        const SizedBox(height: 10),
        Row(children: [
          for (final thing in things.take(3))
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                onTap: () => showDialog(
                    context: context,
                    builder: (_) => ImageDialog(
                        imageUrl: thing.product?.thumbnailFullUrl?.path ?? '')),
                child: ClipRRect(
                  borderRadius: look.innerCorners,
                  child: CustomImageWidget(
                      image: thing.product?.thumbnailFullUrl?.path ?? '',
                      width: 58,
                      height: 58),
                ),
              ),
            ),
          if (things.length > 3)
            Text('+${things.length - 3} ${getTranslated('more', context)}',
                style: textMedium.copyWith(
                    fontSize: 13.5, color: palette.mutedText)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(getTranslated('final_total', context) ?? '',
                  style: textRegular.copyWith(
                      fontSize: 13, color: palette.mutedText)),
              Text(
                  PriceConverter.convertOrderPrice(context, order.orderAmount,
                      market: order.market),
                  style:
                      tajawalHeavy.copyWith(fontSize: 17, color: palette.text)),
            ]),
          ),
          SizedBox(
            width: 150,
            child: CustomButton(
                isLoading: again.isLoading,
                buttonText: getTranslated('order_again', context),
                onTap: again.isLoading
                    ? null
                    : () => again.reorder(orderId: order.id.toString())),
          ),
        ]),
      ]),
    );
  }
}

/// The product the shop recommends today, large enough to look at.
class HomeDealOfTheDay extends StatelessWidget {
  const HomeDealOfTheDay({super.key});

  @override
  Widget build(BuildContext context) {
    final product = context.watch<ProductController>().recommendedProduct;
    if (product == null || product.id == -1) return const SizedBox.shrink();
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isCleared = (product.clearanceSale?.discountAmount ?? 0) > 0;
    final discount =
        isCleared ? product.clearanceSale?.discountAmount : product.discount;
    final average = (product.rating?.isNotEmpty ?? false)
        ? double.tryParse(product.rating!.first.average ?? '') ?? 0
        : 0.0;
    final isGone =
        product.currentStock == 0 && product.productType == 'physical';
    void open() => RouterHelper.getProductDetailsRoute(
        action: RouteAction.push, productId: product.id, slug: product.slug);

    return HomePart(
      title: 'deal_of_the_day',
      child: LavkooPanel(
        padding: EdgeInsets.zero,
        onTap: open,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(look.shape.radiusCard)),
              child: AspectRatio(
                aspectRatio: 1.45,
                child: CustomImageWidget(
                    image: product.thumbnailFullUrl?.path ?? ''),
              ),
            ),
            PositionedDirectional(
              top: 10,
              end: 10,
              child: FavouriteButtonWidget(productId: product.id),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (average > 0) ...[
                Row(children: [
                  const Icon(Icons.star_rounded,
                      size: 18, color: BrandColors.star),
                  const SizedBox(width: 4),
                  Text('$average (${product.reviewCount ?? 0})',
                      style: textMedium.copyWith(
                          fontSize: 13, color: palette.mutedText)),
                ]),
                const SizedBox(height: 4),
              ],
              Text(product.name ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textBold.copyWith(
                      fontSize: 17, height: 1.45, color: palette.text)),
              if (isGone)
                Text(getTranslated('out_of_stock', context) ?? '',
                    style: textMedium.copyWith(
                        fontSize: 13.5, color: palette.error)),
              const SizedBox(height: 8),
              Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                        PriceConverter.convertPrice(context, product.unitPrice,
                            discount: discount,
                            discountType: isCleared
                                ? product.clearanceSale?.discountType
                                : product.discountType),
                        style: tajawalBlack.copyWith(
                            fontSize: 21, color: palette.primary)),
                    if ((discount ?? 0) > 0)
                      Text(
                          PriceConverter.convertPrice(
                              context, product.unitPrice),
                          style: textRegular.copyWith(
                              fontSize: 14,
                              color: palette.mutedText,
                              decoration: TextDecoration.lineThrough)),
                  ]),
              const SizedBox(height: 14),
              CustomButton(
                  buttonText: getTranslated('grab_this_deal', context),
                  onTap: open),
            ]),
          ),
        ]),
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
    final palette = look.palette;

    return HomePart(
      title: 'most_demanded_product',
      child: LavkooPanel(
        padding: EdgeInsets.zero,
        onTap: () => RouterHelper.getProductDetailsRoute(
            action: RouteAction.push, productId: wanted.id, slug: wanted.slug),
        child: Column(children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(look.shape.radiusCard)),
            child: AspectRatio(
                aspectRatio: 2.6,
                child:
                    CustomImageWidget(image: wanted.bannerFullUrl?.path ?? '')),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Row(children: [
              for (final (count, what) in [
                (wanted.reviewCount, 'review'),
                (wanted.orderCount, 'order'),
                (wanted.deliveryCount, 'delivery'),
                (wanted.wishlistCount, 'wishes'),
              ])
                Expanded(
                  child: Column(children: [
                    Text('${count ?? 0}',
                        style: tajawalHeavy.copyWith(
                            fontSize: 18, color: palette.text)),
                    Text(getTranslated(what, context) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textRegular.copyWith(
                            fontSize: 12.5, color: palette.mutedText)),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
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
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                          mainAxisExtent:
                              82 + MediaQuery.textScalerOf(context).scale(48),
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
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final shop in shops) SizedBox(width: 92, child: _ShopMark(shop)),
        ]),
      ),
    );
  }
}

class _ShopMark extends StatelessWidget {
  const _ShopMark(this.shop);

  final MostPopularStoreModel shop;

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

    return InkWell(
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
            size: 72,
            picture: shop.imageFullUrl?.path ?? '',
            isShut: isShut || isAway),
        const SizedBox(height: 8),
        Text(shop.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textMedium.copyWith(fontSize: 13, color: palette.text)),
        if (isShut || isAway)
          Text(
              getTranslated(
                  isShut ? 'temporary_closed' : 'close_for_now', context)!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textRegular.copyWith(fontSize: 12, color: palette.error)),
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
          picture: ClipRRect(
            borderRadius: LavkooLook.of(context).innerCorners,
            child: CustomImageWidget(
                image: one.thumbnailFullUrl?.path ?? '', width: 56, height: 56),
          ),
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

  @override
  Widget build(BuildContext context) {
    final brands =
        context.watch<BrandController>().brandModel?.brands ?? const [];
    if (brands.isEmpty) return const SizedBox.shrink();
    final look = LavkooLook.of(context);

    return HomePart(
      title: 'brand',
      onAll: () => RouterHelper.getBrandViewRoute(action: RouteAction.push),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final brand in brands.take(10))
            InkWell(
              onTap: () => RouterHelper.getBrandCategoryRoute(
                  action: RouteAction.push,
                  isBrand: true,
                  id: brand.id,
                  name: brand.name,
                  image: brand.displayImageUrl),
              child: SizedBox(
                width: 96,
                child: Column(children: [
                  Container(
                    width: 80,
                    height: 80,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                        color: look.palette.surface,
                        borderRadius: look.innerCorners,
                        border: Border.all(color: look.palette.border)),
                    child: CustomImageWidget(image: '${brand.displayImageUrl}'),
                  ),
                  const SizedBox(height: 8),
                  Text(brand.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textMedium.copyWith(
                          fontSize: 13, color: look.palette.text)),
                ]),
              ),
            ),
        ]),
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
                child: InkWell(
                  onTap: open,
                  child: ClipRRect(
                    borderRadius: LavkooLook.of(context).cardCorners,
                    child: AspectRatio(
                        aspectRatio: 2,
                        child: CustomImageWidget(image: banner!)),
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
              autoPlay: LavkooMotion.of(context).duration > Duration.zero,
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
        HomeDots(
            count: banners.length, index: controller.footerBannerIndex ?? 0),
      ]),
    );
  }
}

/// Which of several pictures this is.
class HomeDots extends StatelessWidget {
  const HomeDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return ExcludeSemantics(
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var one = 0; one < count; one++)
          AnimatedContainer(
            duration: LavkooMotion.of(context).duration,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: one == index ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
                color: one == index
                    ? palette.primary
                    : palette.primary.withValues(alpha: .24),
                borderRadius: BorderRadius.circular(4)),
          ),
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
