import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_refresh.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/deal/widgets/flash_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart'
    show OpenProduct;
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/features/home/shimmers/product_details_shimmer.dart';
import 'package:syriapharmacy/features/identities/widgets/chosen_by.dart';
import 'package:syriapharmacy/features/identities/widgets/in_a_small_shop.dart';
import 'package:syriapharmacy/features/identities/widgets/way_back_to_the_small_shop.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/asked_about_it.dart';
import 'package:syriapharmacy/features/product_details/widgets/bought_together.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/features/product_details/widgets/other_sellers.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_facts.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_header.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_image_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_kinds.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_order.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_specification_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/what_it_tells.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_title_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/promise_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/related_product_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/shop_info_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/youtube_video_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/widgets/review_section.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_more_product_view_list.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';
import 'package:syriapharmacy/helper/product_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The page of one product: it stands on a lit stage at the head, what is chosen of it is chosen
/// under it, and it is ordered from the bar over the thumb.
class ProductDetails extends StatefulWidget {
  const ProductDetails(
      {super.key,
      required this.productId,
      required this.slug,
      this.isFromWishList = false,
      this.isNotification = false,
      this.fromFlashDeals = false,
      this.heroTag,
      this.image,
      this.inside});

  final int? productId;
  final String? slug;
  final bool isFromWishList;
  final bool isNotification;
  final bool fromFlashDeals;
  final String? heroTag;

  /// The photo it is opened from, which stands here until its own are there.
  final String? image;

  /// The small shop it was opened in, to which it leads back.
  final String? inside;

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  final GlobalKey _photo = GlobalKey();
  final GlobalKey _gallery = GlobalKey();
  final GlobalKey _reviews = GlobalKey();
  final GlobalKey<ProductOrderState> _order = GlobalKey();
  final GlobalKey _bar = GlobalKey();
  final ScrollController _scroll = ScrollController();

  bool _hasAsked = false;

  String get _slug => widget.slug.toString();

  /// Nothing is drawn of a product that another page asked for.
  bool _isWaiting(ProductDetailsController details) =>
      !_hasAsked || details.isDetails || !details.isAbout(_slug);

  @override
  void initState() {
    super.initState();
    AnalyticsReporter.productTaken(widget.productId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    HowFresh.isBack.addListener(_askForThePrice);
  }

  /// The app was away for a while. The page stands as it is, with what was chosen on it, until the product has come again.
  void _askForThePrice() {
    if (!mounted) return;
    final details = context.read<ProductDetailsController>();
    if (_isWaiting(details)) return;
    details.getProductDetails(context, _slug, _slug, isAnew: true);
  }

  /// A page opened over this one asked for another product: once this is in front again it asks for
  /// its own.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isInFront = ModalRoute.isCurrentOf(context) ?? true;
    final isAnothers =
        _hasAsked && !context.read<ProductDetailsController>().isAbout(_slug);
    if (!isInFront || !isAnothers) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scroll.jumpTo(0);
      _ask();
    });
  }

  @override
  void dispose() {
    HowFresh.isBack.removeListener(_askForThePrice);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (!mounted) return;
    _hasAsked = true;
    context.read<ProductDetailsController>()
      ..removePrevLink()
      ..setImageSliderSelectedIndex(0, isUpdate: false)
      ..getProductDetails(context, _slug, _slug)
      ..getCount(_slug, context)
      ..getSharableLink(_slug, context);
    context.read<ReviewController>()
      ..removePrevReview()
      ..getReviewList(1, productSlug: widget.slug);
    context.read<ProductController>()
      ..removePrevRelatedProduct()
      ..initRelatedProductList(_slug, context);
    context.read<ShopController>().emptyProductDetailsSeller();
  }

  void _leave() {
    if (!Navigator.of(context).canPop()) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _share() {
    final link = context.read<ProductDetailsController>().sharableLink;
    if (link != null) SharePlus.instance.share(ShareParams(text: link));
  }

  void _showReviews() {
    final place = _reviews.currentContext;
    if (place == null) return;
    final motion = LavkooMotion.of(context);
    Scrollable.ensureVisible(place,
        alignment: .12, duration: motion.duration, curve: motion.curve);
  }

  /// The photo that is seen goes into the basket; where the page is read further it sets out from
  /// the bar.
  void _fly(ProductDetailsModel product) {
    final shown = context.read<ProductDetailsController>().imageSliderIndex;
    final photo =
        (product.imagesFullUrl ?? const []).elementAtOrNull(shown ?? 0)?.path ??
            product.thumbnailFullUrl?.path;
    if (photo == null) return;
    final stage = _photo.currentContext?.findRenderObject();
    final isInSight = stage is RenderBox &&
        stage.hasSize &&
        stage.localToGlobal(stage.size.center(Offset.zero)).dy >
            LavkooGallery.header;
    flyToBasket(isInSight ? _photo : _bar, photo);
  }

  @override
  Widget build(BuildContext context) =>
      WearsASmallShop(slug: widget.inside, child: Builder(builder: _whole));

  Widget _whole(BuildContext context) {
    final details = context.watch<ProductDetailsController>();
    final isWaiting = _isWaiting(details);
    final answered = isWaiting ? null : details.productDetailsModel;
    final product = answered?.userId == null ? null : answered;
    final choice = product == null ? null : details.choiceOf(product);

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (hasLeft, _) {
        if (!hasLeft) _leave();
      },
      child: Scaffold(
        backgroundColor: LavkooLook.of(context).palette.background,
        extendBody: true,
        body: AroundTheScreen(
          slug: 'shop-product',
          subject: {if (widget.slug case final slug?) 'product_slug': slug},
          builder: (context, parts) => LavkooGround(
            child: Stack(children: [
              StripsOverTheScreen(
                child: OpenProduct(
                  id: product?.id,
                  child: _page(parts, choice, isWaiting: isWaiting),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ProductHeader(
                  scroll: _scroll,
                  name: _nameOf(product),
                  onBack: _leave,
                  onShare: product == null ? null : _share,
                  stage: parts.hasAbove
                      ? null
                      : LavkooGallery.heightOf(context,
                          look: LavkooLook.of(context),
                          photos: product?.imagesFullUrl?.length ?? 1),
                ),
              ),
            ]),
          ),
        ),
        bottomNavigationBar: choice == null
            ? null
            : LavkooActionBar(
                child: KeyedSubtree(
                  key: _bar,
                  child: ProductOrder(
                    key: _order,
                    choice: choice,
                    onAdded: () => _fly(choice.product),
                  ),
                ),
              ),
      ),
    );
  }

  /// The header has no room for the maker, whom the page names over the product.
  String _nameOf(ProductDetailsModel? product) => withoutMaker(
      product?.name ?? '',
      context.watch<BrandController>().makerOf(product?.brandId)?.name ?? '');

  bool get _sellersAreChosen =>
      context
          .read<SplashController>()
          .configModel
          ?.capabilities
          .has(Capabilities.productCards) ??
      false;

  /// The slug of the shop that sells [product].
  String _shopOf(ProductDetailsModel product) =>
      (product.addedBy == 'seller'
          ? product.seller?.shop?.slug
          : context.read<SplashController>().configModel?.inHouseShop?.slug) ??
      '';

  Widget _page(ScreenParts parts, ProductChoice? choice,
      {required bool isWaiting}) {
    final top = MediaQuery.viewPaddingOf(context).top + LavkooGallery.header;

    return LavkooRefresh(
      onRefresh: _ask,
      from: top,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics()),
        slivers: [
          parts.above(clear: top + 12),
          if (isWaiting) ...[
            SliverToBoxAdapter(
              child: ProductDetailsShimmer(
                  galleryKey: _gallery,
                  photoKey: _photo,
                  heroTag: widget.heroTag,
                  image: widget.image),
            ),
            parts.below(),
          ] else if (choice == null) ...[
            _NotThere(onRetry: _ask),
            parts.below(),
          ] else
            ..._product(parts, choice),
          parts.foot,
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 24),
          ),
        ],
      ),
    );
  }

  List<Widget> _product(ScreenParts parts, ProductChoice choice) {
    final product = choice.product;
    final words = ProductHelper.removeIframe(product.details ?? '');
    final film = product.videoUrl;
    final hasFilm = film != null &&
        context.read<ProductDetailsController>().isValidYouTubeUrl(film);

    return [
      SliverToBoxAdapter(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ProductImageWidget(
              productImageKey: _photo,
              galleryKey: _gallery,
              choice: choice,
              heroTag: widget.heroTag,
              arrivedAs: widget.image),
          if (widget.inside case final slug?) WayBackFromAProduct(slug: slug),
          if (widget.fromFlashDeals)
            FlashStrip(
                words: getTranslated(
                    'this_product_is_now_on_a_flash_deal', context)),
          _Words(
            top: 14,
            child: ProductTitleWidget(choice: choice, onReviews: _showReviews),
          ),
          if (ProductKinds.isOneOf(product))
            _Words(child: ProductKinds(product: product)),
          _Words(top: 20, child: ProductFacts(choice: choice)),
          _Words(top: 16, child: BuyNow(choice: choice, order: _order)),
          if (product.card case final card?
              when card.offers.length > 1 &&
                  widget.inside == null &&
                  _sellersAreChosen)
            OtherSellers(card: card, choice: choice),
          if (product.slug case final slug? when widget.inside == null)
            BoughtTogether(
                key: ValueKey(slug), choice: choice, onAdded: () => _fly(product)),
          if (product.id case final id?) ChosenBy(product: id),
          if (product.productType == 'digital') _Makers(product: product),
          if (product.facts.isNotEmpty) WhatItTells(facts: product.facts),
          if (words.trim().isNotEmpty)
            ProductSpecificationWidget(productSpecification: words),
          if (hasFilm)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: LavkooWindow(
                outline: RoundOutline(LavkooLook.of(context).cardCorners),
                isDimmed: false,
                child: YoutubeVideoWidget(url: film),
              ),
            ),
          KeyedSubtree(key: _reviews, child: const ReviewSection()),
          if (product.id case final id?) AskedAboutIt(key: ValueKey(id), product: id),
          ShopInfoWidget(sellerId: _shopOf(product)),
          if (!parts.holds('usp_strip')) const PromiseWidget(),
          const RelatedProductWidget(),
        ]),
      ),
      // The shop's other products go on as they are read, so what a merchant put under the product
      // stands before them.
      parts.below(goesOn: true),
      SliverToBoxAdapter(child: _MoreHeading(product: product)),
      ShopMoreProductViewList(
          scrollController: _scroll,
          shop: _shopOf(product),
          productId: product.id!),
    ];
  }
}

/// Words that lie on the page's own ground, a group of them well apart from the one before.
class _Words extends StatelessWidget {
  const _Words({required this.child, this.top = 26});

  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: EdgeInsets.fromLTRB(20, top, 20, 0), child: child);
}

/// The shop has no such product, or did not answer about it: the stage is there, with nothing on it to be sold and its lamp turned down.
class _NotThere extends StatelessWidget {
  const _NotThere({required this.onRetry});

  final Future<void> Function() onRetry;

  static const double _still = 200;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: ValueListenableBuilder(
          valueListenable: ShopsAnswer.trouble,
          builder: (context, trouble, _) => Column(children: [
            LavkooGallery(
              look: LavkooLook.of(context),
              heroTag: 'no-product',
              photos: const [],
              isGone: true,
              instead: Align(
                alignment: Alignment.bottomCenter,
                child: LavkooStill(
                    trouble == null
                        ? LavkooScene.bottleEmpty
                        : LavkooScene.candleOut,
                    size: _still),
              ),
            ),
            const SizedBox(height: 26),
            if (trouble == null)
              const _NotForSale()
            else
              LavkooNoAnswer(onRetry: onRetry),
          ]),
        ),
      );
}

class _NotForSale extends StatelessWidget {
  const _NotForSale();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(children: [
          LavkooEvenLines(Text(
            getTranslated('product_not_for_sale', context) ?? '',
            textAlign: TextAlign.center,
            style: tajawalBlack.copyWith(
                fontSize: 23,
                height: 1.4,
                color: LavkooLook.of(context).palette.text),
          )),
          const SizedBox(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: LavkooButton(
              look: LavkooLook.of(context),
              label: getTranslated('continue_shopping', context) ?? '',
              onTap: () => LavkooPage.leave(context),
            ),
          ),
        ]),
      );
}

/// Who wrote and who published what is read or heard rather than sent.
class _Makers extends StatelessWidget {
  const _Makers({required this.product});

  final ProductDetailsModel product;

  @override
  Widget build(BuildContext context) {
    String all(List<String?>? names) => oneAfterAnother(context, [
          for (final name in names ?? const <String?>[])
            if (name?.trim() case final written? when written.isNotEmpty)
              written
        ]);
    final makers = [
      for (final (key, names) in [
        ('publishing_housec', all(product.publishingHouse)),
        ('author', all(product.authors)),
      ])
        if (names.isNotEmpty)
          LavkooFact(
              (getTranslated(key, context) ?? '').replaceAll(':', '').trim(),
              names),
    ];

    return makers.isEmpty
        ? const SizedBox.shrink()
        : _Words(top: 16, child: Column(children: makers));
  }
}

/// Leads from the shop's other products to the shop.
class _MoreHeading extends StatelessWidget {
  const _MoreHeading({required this.product});

  final ProductDetailsModel product;

  @override
  Widget build(BuildContext context) {
    final more =
        context.watch<SellerProductController>().sellerMoreProduct?.products;
    if (more == null || more.isEmpty) return const SizedBox.shrink();

    return LavkooHeading(getTranslated('more_from_the_shop', context)!,
        padding: const EdgeInsetsDirectional.fromSTEB(20, 28, 8, 6),
        trailing: LavkooAll(onTap: () => _visit(context)));
  }

  void _visit(BuildContext context) {
    if (product.addedBy == 'seller') {
      final shop = product.seller?.shop;
      RouterHelper.getTopSellerRoute(
        action: RouteAction.push,
        slug: shop?.slug,
        sellerId: product.seller?.id,
        temporaryClose: shop?.temporaryClose,
        vacationStatus: shop?.vacationStatus ?? false,
        vacationEndDate: shop?.vacationEndDate,
        vacationStartDate: shop?.vacationStartDate,
        vacationDurationType: shop?.vacationDurationType,
        name: shop?.name,
        banner: shop?.bannerFullUrl?.path,
        image: shop?.imageFullUrl?.path,
        fromMore: true,
      );
      return;
    }

    final config = context.read<SplashController>().configModel;
    RouterHelper.getTopSellerRoute(
      action: RouteAction.push,
      sellerId: 0,
      fromMore: true,
      slug: config?.inHouseShop?.slug,
      temporaryClose: config?.inhouseTemporaryClose?.status ?? false,
      vacationStatus: config?.inhouseVacationAdd?.status,
      vacationEndDate: config?.inhouseVacationAdd?.vacationEndDate,
      vacationStartDate: config?.inhouseVacationAdd?.vacationStartDate,
      vacationDurationType: config?.inhouseVacationAdd?.vacationDurationType,
      name: config?.inHouseShop?.name,
      banner: config?.inHouseShop?.bannerFullUrl?.path,
      image: config?.inHouseShop?.imageFullUrl?.path,
    );
  }
}
