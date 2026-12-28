import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/deal/widgets/flash_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart'
    show OpenProduct;
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart'
    show NoInternetOrDataScreenWidget;
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/widgets/bottom_cart_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_image_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_specification_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_title_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/promise_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/related_product_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/review_and_specification_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/shop_info_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/youtube_video_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/home/shimmers/product_details_shimmer.dart';
import 'package:syriapharmacy/features/review/widgets/review_section.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_more_product_view_list.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/product_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:share_plus/share_plus.dart';
import 'package:add_to_cart_animation/add_to_cart_animation.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';

class ProductDetails extends StatefulWidget {
  final int? productId;
  final String? slug;
  final bool isFromWishList;
  final bool isNotification;
  final bool fromFlashDeals;
  final String? heroTag;
  final String? image; // thumbnail URL for instant Hero display during shimmer
  const ProductDetails(
      {super.key,
      required this.productId,
      required this.slug,
      this.isFromWishList = false,
      this.isNotification = false,
      this.fromFlashDeals = false,
      this.heroTag,
      this.image});

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  final GlobalKey productImageKey = GlobalKey();
  final GlobalKey _gallery = GlobalKey();
  final GlobalKey<CartIconKey> cartDetailsKey = GlobalKey<CartIconKey>();
  Function(GlobalKey)? runAddToCartAnimation;

  final GlobalKey<BottomCartWidgetState> _buy = GlobalKey();
  final GlobalKey _faces = GlobalKey();

  String get _slug => widget.slug.toString();
  bool _hasAsked = false;

  /// Nothing is drawn of a product that another page asked for.
  bool _isWaiting(ProductDetailsController details) =>
      !_hasAsked || details.isDetails || !details.isAbout(_slug);

  Future<void> _loadData(BuildContext context) async {
    if (!mounted) return;
    _hasAsked = true;
    Provider.of<ProductDetailsController>(context, listen: false)
        .getProductDetails(
            context, widget.slug.toString(), widget.slug.toString());
    Provider.of<ReviewController>(context, listen: false).removePrevReview();
    Provider.of<ProductDetailsController>(context, listen: false)
        .removePrevLink();
    Provider.of<ReviewController>(context, listen: false)
        .getReviewList(1, productSlug: widget.slug);
    Provider.of<ProductController>(context, listen: false)
        .removePrevRelatedProduct();
    Provider.of<ProductController>(context, listen: false)
        .initRelatedProductList(widget.slug.toString(), context);
    Provider.of<ProductDetailsController>(context, listen: false)
        .getCount(widget.slug.toString(), context);
    Provider.of<ProductDetailsController>(context, listen: false)
        .getSharableLink(widget.slug.toString(), context);
    Provider.of<ProductDetailsController>(context, listen: false)
        .setImageSliderSelectedIndex(0, isUpdate: false);
    Provider.of<ShopController>(context, listen: false)
        .emptyProductDetailsSeller();
  }

  final ScrollController _scrollController = ScrollController();
  double _appBarOpacity = 0.0;

  @override
  void initState() {
    Provider.of<ProductDetailsController>(context, listen: false)
        .selectReviewSection(false, isUpdate: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadData(context);
      }
    });

    _scrollController.addListener(() {
      double offset = _scrollController.offset;
      double newOpacity = (offset / 150).clamp(0.0, 1.0);
      if (newOpacity != _appBarOpacity) {
        setState(() {
          _appBarOpacity = newOpacity;
        });
      }
    });
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isInFront = ModalRoute.isCurrentOf(context) ?? true;
    if (_hasAsked &&
        isInFront &&
        !context.read<ProductDetailsController>().isAbout(_slug)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollController.jumpTo(0);
        _loadData(context);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) async {
        if (widget.isNotification) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        } else {
          return;
        }
      },
      child: AddToCartAnimation(
        cartKey: cartDetailsKey,
        height: 30,
        width: 30,
        opacity: 0.85,
        dragAnimation: const DragToCartAnimationOptions(
          rotation: true,
        ),
        jumpAnimation: const JumpAnimationOptions(),
        createAddToCartAnimation: (addToCartAnimationMethod) {
          runAddToCartAnimation = addToCartAnimationMethod;
        },
        child: Scaffold(
          backgroundColor: look.palette.background,
          // The page runs on beneath the slab it is bought from.
          extendBody: true,
          body: Stack(
          children: [
            AroundTheScreen(
              slug: 'shop-product',
              subject: {if (widget.slug case final slug?) 'product_slug': slug},
              builder: (context, parts) => StripsOverTheScreen(
                child: RefreshIndicator(
                  onRefresh: () async => _loadData(context),
                  child: Consumer<ProductDetailsController>(
                    builder: (context, details, _) => OpenProduct(
                      id: _isWaiting(details)
                          ? null
                          : details.productDetailsModel?.id,
                      child: CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        slivers: [
                          // Clear of the bar over the page.
                          parts.above(
                              clear: MediaQuery.viewPaddingOf(context).top +
                                  _bar +
                                  12),
                          ..._slivers(context, details, parts),
                          parts.foot,
                          SliverToBoxAdapter(
                              child: SizedBox(
                                  height:
                                      MediaQuery.paddingOf(context).bottom +
                                          12)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Consumer<ProductDetailsController>(
                builder: (context, details, child) {
                  return _wornBar(context, look, details);
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: Consumer<ProductDetailsController>(
            builder: (context, details, child) {
          return !_isWaiting(details) &&
                  details.productDetailsModel?.userId != null
              ? BottomCartWidget(
 key: _buy,
                  product: details.productDetailsModel,
                  cartDetailsKey: cartDetailsKey,
                  onAddToCart: () {
                    final photos =
                          details.productDetailsModel?.imagesFullUrl;
                      if (photos != null && photos.isNotEmpty) {
                        flyToBasket(productImageKey, '${photos.first.path}');
                      }
                      return;
                  },
                )
              : const SizedBox();
        }),
      ),
      ),
    );
  }

  /// The height of the bar over the page.
  static const double _bar = 56;

  List<Widget> _slivers(BuildContext context, ProductDetailsController details,
      ScreenParts parts) {
    if (_isWaiting(details)) {
      return [
        SliverToBoxAdapter(
            child: ProductDetailsShimmer(
                galleryKey: _gallery,
                photoKey: productImageKey,
                heroTag: widget.heroTag,
                image: widget.image)),
        parts.below(),
      ];
    }
    final product = details.productDetailsModel;
    if (product?.userId == null) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 64),
            child: const LavkooNoAnswer(),
          ),
        ),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: NoInternetOrDataScreenWidget(
              isNoInternet: false,
              icon: Images.noProduct,
              message: 'no_product_found'),
        ),
        parts.below(),
      ];
    }
    final average = double.tryParse(product!.averageReview ?? '0') ?? 0;
    final specification = ProductHelper.removeIframe(product.details ?? '');

    return [
      SliverToBoxAdapter(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ProductImageWidget(
              productImageKey: productImageKey,
              galleryKey: _gallery,
              productModel: product,
              fromFlashDeals: widget.fromFlashDeals,
              heroTag: widget.heroTag,
              arrivedAs: widget.image),
          if (widget.fromFlashDeals)
            FlashStrip(
                words: getTranslated(
                    'this_product_is_now_on_a_flash_deal', context)),
          ProductTitleWidget(
            productModel: product,
            averageRatting: product.averageReview ?? "0",
            onReviews: () => _showReviews(details),
            onChoose: () => _buy.currentState?.choose(),
          ).animateSectionEntrance(index: 1),
          if (product.productType == 'digital') _Makers(product: product),
          _Promises(),
          ShopInfoWidget(
              sellerId: product.addedBy == 'seller'
                  ? product.seller!.shop!.slug!.toString()
                  : context
                      .read<SplashController>()
                      .configModel!
                      .inHouseShop!
                      .slug!),
          _WhatsApp(isSellers: product.addedBy == 'seller'),
          SizedBox(key: _faces, height: 4),
          ReviewAndSpecificationSectionWidget(averageReview: average),
          AnimatedSwitcher(
            duration: LavkooMotion.of(context).duration,
            layoutBuilder: (current, earlier) => Stack(
                alignment: Alignment.topCenter,
                children: [...earlier, if (current != null) current]),
            child: details.isReviewSelected
                ? ReviewSection(
                    key: const ValueKey('reviews'), details: details)
                : Column(
                    key: const ValueKey('specification'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        if (specification.trim().isNotEmpty)
                          ProductSpecificationWidget(
                              productSpecification: specification),
                        if (product.videoUrl != null &&
                            details.isValidYouTubeUrl(product.videoUrl!))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: ClipRRect(
                              borderRadius: LavkooLook.of(context).cardCorners,
                              child: YoutubeVideoWidget(url: product.videoUrl),
                            ),
                          ),
                      ]),
          ),
          const RelatedProductWidget(),
        ]),
      ),
      // The shop's other products go on as they are read, so what a merchant put under the product
      // stands before them.
      parts.below(goesOn: true),
      SliverToBoxAdapter(child: _MoreHeading(product: product)),
      ShopMoreProductViewList(
          scrollController: _scrollController,
          sellerId: product.userId!,
          heroTagSuffix: hashCode.toString()),
    ];
  }

  void _showReviews(ProductDetailsController details) {
    details.selectReviewSection(true);
    final place = _faces.currentContext;
    if (place == null) return;
    final motion = LavkooMotion.of(context);
    Scrollable.ensureVisible(place,
        alignment: .12, duration: motion.duration, curve: motion.curve);
  }

  /// The bar over the page: three plates on the photo, which gather into one slab as the page
  /// scrolls under it.
  Widget _wornBar(BuildContext context, LavkooLook look,
      ProductDetailsController details) {
    final palette = look.palette;
    final product = _isWaiting(details) ? null : details.productDetailsModel;
    final isGathered = _appBarOpacity > .5;

    Widget plate(Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.surface.withValues(alpha: isGathered ? 0 : .9),
          ),
          child: child,
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(
          10, MediaQuery.viewPaddingOf(context).top + 6, 10, 0),
      child: LavkooGlass(
        look: look,
        place: GlassPlace.header,
        strength: _appBarOpacity,
        child: SizedBox(
          height: _bar,
          child: Row(children: [
            const SizedBox(width: 4),
            plate(IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  RouterHelper.getDashboardRoute(
                      action: RouteAction.pushNamedAndRemoveUntil);
                }
              },
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  size: 17, color: palette.text),
            )),
            Expanded(
              child: ExcludeSemantics(
                excluding: !isGathered,
                child: AnimatedOpacity(
                  opacity: isGathered ? 1 : 0,
                  duration:
                      LavkooMotion.of(context).time(MotionFeature.header, .5),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(product?.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: textBold.copyWith(
                            fontSize: 15, color: palette.text)),
                  ),
                ),
              ),
            ),
            if (product != null) ...[
              plate(IconButton(
                tooltip: getTranslated('share', context),
                onPressed: () {
                  if (details.sharableLink != null) {
                    SharePlus.instance
                        .share(ShareParams(text: details.sharableLink!));
                  }
                },
                icon: Icon(Icons.ios_share_rounded,
                    size: 19, color: palette.text),
              )),
              const SizedBox(width: 6),
              plate(FavouriteButtonWidget(
                backgroundColor: Colors.transparent,
                productId: product.id,
                fromProductDetails: true,
              )),
              const SizedBox(width: 4),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Who wrote and who published what is read or heard rather than sent.
class _Makers extends StatelessWidget {
  const _Makers({required this.product});

  final ProductDetailsModel product;

  @override
  Widget build(BuildContext context) {
    String name(String key) => (getTranslated(key, context) ?? '')
        .replaceAll(':', '')
        .trim();
    String all(List<String?>? names) => (names ?? const [])
        .where((name) => name?.trim().isNotEmpty ?? false)
        .join('، ');
    final houses = all(product.publishingHouse);
    final authors = all(product.authors);
    if (houses.isEmpty && authors.isEmpty) return const SizedBox.shrink();

    return LavkooPanel(
      child: Column(children: [
        if (houses.isNotEmpty) LavkooFact(name('publishing_housec'), houses),
        if (authors.isNotEmpty) LavkooFact(name('author'), authors),
      ]),
    );
  }
}

class _Promises extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final config = context.watch<SplashController>().configModel;

    return config?.activeTheme == 'default' &&
            (config?.companyReliability?.any((item) => item.status == 1) ??
                false)
        ? const PromiseWidget()
        : const SizedBox.shrink();
  }
}

/// A word with whoever sells it, in the app the customer already talks in.
class _WhatsApp extends StatelessWidget {
  const _WhatsApp({required this.isSellers});

  final bool isSellers;

  @override
  Widget build(BuildContext context) {
    final seller =
        context.watch<ShopController>().sellerInfoModelProductDetails?.seller;
    final phone = isSellers
        ? seller?.phone ?? seller?.shop?.contact
        : context.read<SplashController>().configModel?.companyPhone;
    if (phone == null || phone.isEmpty) return const SizedBox.shrink();

    return LavkooPanel(
      padding: EdgeInsets.zero,
      child: LavkooRow(
        title: getTranslated('contact_via_whatsapp', context) ??
            'Contact via WhatsApp',
        picture: Lottie.asset('assets/lottie/Whatsapp.json',
            controller: LavkooMotion.stillFrame(context),
            width: 32,
            height: 32,
            repeat: true),
        onTap: () async {
          final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
          final whatsappUrl = Uri.parse("https://wa.me/$cleanPhone");
          final errorMsg =
              getTranslated('could_not_launch_whatsapp', context) ??
                  'Could not launch WhatsApp';
          if (await canLaunchUrl(whatsappUrl)) {
            await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
          } else if (context.mounted) {
            showCustomSnackBar(errorMsg, context);
          }
        },
      ),
    );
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
        trailing: LavkooAll(onTap: () => _visit(context)));
  }

  void _visit(BuildContext context) {
                      if (product.addedBy ==
                          'seller') {
                        RouterHelper.getTopSellerRoute(
                          action: RouteAction.push,
                          slug: product.seller?.shop?.slug,
                          sellerId: product.seller?.id,
                          temporaryClose: product.seller
                              ?.shop
                              ?.temporaryClose,
                          vacationStatus: product.seller
                                  ?.shop
                                  ?.vacationStatus ??
                              false,
                          vacationEndDate: product.seller
                              ?.shop
                              ?.vacationEndDate,
                          vacationStartDate: product.seller
                              ?.shop
                              ?.vacationStartDate,
                          vacationDurationType: product.seller
                              ?.shop?.vacationDurationType,
                          name: product.seller?.shop?.name,
                          banner: product.seller?.shop?.bannerFullUrl?.path,
                          image: product.seller?.shop?.imageFullUrl?.path,
                          fromMore: true,
                        );
                      } else {
                        RouterHelper.getTopSellerRoute(
                            sellerId: 0,
                            fromMore: true,
                            slug: context.read<SplashController>()
                                .configModel
                                ?.inHouseShop
                                ?.slug,
                            temporaryClose: context.read<SplashController>()
                                    .configModel
                                    ?.inhouseTemporaryClose
                                    ?.status ??
                                false,
                            vacationStatus: context.read<SplashController>()
                                .configModel
                                ?.inhouseVacationAdd
                                ?.status,
                            vacationEndDate: context.read<SplashController>()
                                .configModel
                                ?.inhouseVacationAdd
                                ?.vacationEndDate,
                            vacationStartDate: context.read<SplashController>()
                                .configModel
                                ?.inhouseVacationAdd
                                ?.vacationStartDate,
                            vacationDurationType: context.read<SplashController>()
                                .configModel
                                ?.inhouseVacationAdd
                                ?.vacationDurationType,
                            name: context.read<SplashController>()
                                .configModel
                                ?.inHouseShop
                                ?.name,
                            banner: context.read<SplashController>()
                                .configModel
                                ?.inHouseShop
                                ?.bannerFullUrl
                                ?.path,
                            image: context.read<SplashController>().configModel?.inHouseShop?.imageFullUrl?.path);
                      }
                    }
}
