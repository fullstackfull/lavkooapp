import 'dart:async';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_item_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/deal_panel.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shade_under_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_shop_header.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/held_by_hand.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// Every product rail, whatever feeds it.
///
/// Five section types share this renderer because the difference between "featured products" and
/// "this category's products" is a URL the server already worked out — the section carries a
/// `source`, the renderer fetches it, and the layout comes from the merchant's `style` setting.
/// That is what makes a second product rail on the home page a builder action rather than a release.
///
/// The rail owns three states and draws all of them: loading (a shimmer the width of the real
/// cards), empty (nothing at all — never an empty titled band), and loaded.
class ProductSectionRenderer extends SectionRenderer {
  const ProductSectionRenderer();

  @override
  List<String> get types => const [
        'product_slider',
        'featured_deal',
        'clearance_sale',
        'deal_of_the_day',
        'flash_deal',
        // One picked scope's products — the server points their source at the right endpoint.
        'category_showcase',
        'brand_showcase',
        'bundle',
        // One shop and what it is selling: the same rail, introduced by the
        // shop it belongs to.
        'vendor_showcase',
        // What this phone's customer opened, asked for by number.
        'recently_viewed',
      ];

  /// Whether [section] shows products that are sold one by one, which the shop is asked for.
  static bool sells(ThemeSectionSchema section) =>
      section.source.isApi &&
      section.type != 'bundle' &&
      const ProductSectionRenderer().types.contains(section.type);

  /// A rail whose source names no endpoint has nothing to fetch and nothing inline to show.
  @override
  bool canRender(ThemeSectionSchema section) =>
      section.source.isApi ||
      section.type == 'recently_viewed' && section.source.isDevice;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      section.type == 'recently_viewed'
          ? _RecentlyViewedProducts(
              key: ValueKey(section.uuid), section: section)
          : _ProductSection(section: section);
}

/// The products opened on this phone, or nothing where none was.
class _RecentlyViewedProducts extends StatefulWidget {
  const _RecentlyViewedProducts({super.key, required this.section});

  final ThemeSectionSchema section;

  @override
  State<_RecentlyViewedProducts> createState() =>
      _RecentlyViewedProductsState();
}

class _RecentlyViewedProductsState extends State<_RecentlyViewedProducts> {
  List<int> _ids = const [];
  bool _isInSight = true;

  @override
  void initState() {
    super.initState();
    RecentlyViewed.changes.addListener(_look);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A page that lies under another is not asked for again until it is back.
    _isInSight = ModalRoute.of(context)?.isCurrent ?? true;
    _look();
  }

  @override
  void dispose() {
    RecentlyViewed.changes.removeListener(_look);
    super.dispose();
  }

  Future<void> _look() async {
    if (!_isInSight) return;
    final ids = await RecentlyViewed.ids();
    if (mounted && !listEquals(ids, _ids)) setState(() => _ids = ids);
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final here = OpenProduct.of(context);
    final asked = _ids
        .where((id) => id != here)
        .take(section.settings.integer('limit', 8).clamp(1, RecentlyViewed.most))
        .toList();
    if (asked.isEmpty) return const SizedBox.shrink();

    return _ProductSection(
      section: section.fedBy(section.source.askingForThese(asked),
          uuid: '${section.uuid}#${asked.join('-')}'),
      usualTitle: getTranslated('recentlyViewed', context),
    );
  }
}

/// The product a page is about, which its own list of opened products leaves out.
class OpenProduct extends InheritedWidget {
  const OpenProduct({super.key, required this.id, required super.child});

  final int? id;

  static int? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OpenProduct>()?.id;

  @override
  bool updateShouldNotify(OpenProduct old) => old.id != id;
}

class _ProductSection extends StatefulWidget {
  const _ProductSection({required this.section, this.usualTitle});

  final ThemeSectionSchema section;

  /// The title of a section its merchant gave none.
  final String? usualTitle;

  @override
  State<_ProductSection> createState() => _ProductSectionState();
}

class _ProductSectionState extends State<_ProductSection> {
  /// Requests this section's data if the controller does not hold it.
  ///
  /// Called from build, not initState, on purpose: Flutter reuses this State when a republish
  /// swaps the section in place (same widget type, same position), so initState never runs again —
  /// and a republish also clears fetched data, which would have left the section on its shimmer
  /// forever. loadSectionData is idempotent, so asking on every build is safe; the post-frame
  /// deferral keeps the notify out of the build.
  void _ensureDataRequested() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DynamicThemeController>().loadSectionData(widget.section);
    });
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final limit = section.settings.integer('limit', 10).clamp(1, 40);

    // Any deal section whose source carries an end draws the clock — the flash deal ticks to
    // its own end, the deal of the day to midnight — exactly where the storefront draws one.
    final endsAt = section.source.endsAt;
    final showClock = section.settings.flag('countdown', true) &&
        endsAt != null &&
        endsAt.isAfter(DateTime.now());

    final isAFlash = section.type == 'flash_deal';

    // The flash deal's "show the deal's products" toggle: off means the panel with the clock alone,
    // as the web renders it — and nothing at all once there is nothing to count to.
    if (!section.settings.flag('products', true)) {
      if (!showClock) return const SizedBox.shrink();
      return ThemeSectionShell(
          section: section,
          hasHeading: false,
          child: _flash(const [], endsAt));
    }

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final response = controller.dataFor(section);
        if (response == null) _ensureDataRequested();

        final isOfAShop = section.type == 'vendor_showcase';
        final isADeal = isAFlash || section.type == 'deal_of_the_day';
        final usualTitle = widget.usualTitle ??
            section.settings.part('brand').string('name') ??
            (section.type == 'category_showcase' ? section.viewAll.label : null);

        if (response == null || controller.isSectionLoading(section)) {
          return ThemeSectionShell(
            section: section,
            hasHeading: !isOfAShop && !isADeal,
            trailing: isOfAShop || isADeal
                ? null
                : ThemeViewAll.forSection(section),
            usualTitle: usualTitle,
            child: Column(children: [
              if (isOfAShop) ThemeShopHeader(section: section),
              if (isADeal) const _DealBones(),
              ProductRailShimmer(
                  hasAction: section.settings.flag('add_to_cart', true)),
            ]),
          );
        }

        final products = productsFrom(response.response?.data).take(limit).toList();

        // A rail that resolved to nothing disappears entirely. The merchant sees why in the
        // builder's readiness panel; a shopper should never meet a titled band with no contents.
        // A shop is shown by itself where it sells nothing just now.
        if (products.isEmpty) {
          return !isOfAShop || section.settings.part('shop').raw.isEmpty
              ? const SizedBox.shrink()
              : ThemeSectionShell(
                  section: section,
                  hasHeading: false,
                  child: ThemeShopHeader(section: section));
        }

        final isOfTheDay = section.type == 'deal_of_the_day';
        final Widget content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isOfAShop) ThemeShopHeader(section: section),
            if (section.type == 'category_showcase')
              SectionPart(child: _InnerCategories(section: section)),
            if (isAFlash) ...[
              _flash(products, showClock ? endsAt : null),
              const SizedBox(height: 18),
            ],
            if (isOfTheDay)
              _ofTheDay(products.first, showClock ? endsAt : null)
            else
              _layout(section, products),
          ],
        );

        final brand = section.settings.part('brand');

        return ThemeSectionShell(
          section: section,
          // A shop and a deal are introduced by what is drawn above their products.
          hasHeading: !isOfAShop && !isAFlash && !isOfTheDay,
          trailing: isOfAShop || isAFlash || isOfTheDay
              ? null
              : ThemeViewAll.forSection(section),
          hasParts: true,
          lead: _CategoryBanner.of(section),
          usualTitle: usualTitle,
          usualEyebrow: _usualEyebrow(context),
          mark: section.type == 'brand_showcase' &&
                  section.settings.flag('logo', true) &&
                  brand.string('image') != null
              ? _BrandMark(brand: brand)
              : null,
          child: content,
        );
      },
    );
  }

  /// The small line the website writes over a row its merchant gave none.
  String? _usualEyebrow(BuildContext context) =>
      switch (widget.section.type) {
        'product_slider' => getTranslated('curated_for_you', context),
        'featured_deal' => getTranslated('featured_deal', context),
        'clearance_sale' => getTranslated('clearance_sale', context),
        _ => null,
      };

  Widget _flash(List<Product> products, DateTime? endsAt) {
    final section = widget.section;

    return DealPanel(
      eyebrow: section.eyebrow,
      title: section.title ??
          section.source.title ??
          getTranslated('flash_deal', context) ??
          '',
      subtitle: section.subtitle ??
          getTranslated('grab_the_best_offers_before_time_runs_out', context),
      endsAt: endsAt,
      isCentred: productLayoutFor(section.type, section.variant) !=
          ProductLayout.dealStrip,
      photos: [
        for (final product in products.take(3))
          if (product.thumbnailFullUrl?.path case final String photo) photo,
      ],
      button: getTranslated('shop_the_deal', context) ?? '',
      onTap: () => section.viewAll.isNone
          ? RouterHelper.getFlashDealScreenViewRoute(action: RouteAction.push)
          : const ThemeActionResolver().go(context, section.viewAll),
    );
  }

  Widget _ofTheDay(Product product, DateTime? endsAt) {
    final section = widget.section;
    final layout = productLayoutFor(section.type, section.variant);
    final isSmall = layout == ProductLayout.dealCard;

    return DealPanel(
      eyebrow: section.eyebrow ?? getTranslated('deal_of_the_day', context),
      title: section.title ?? section.source.title ?? product.name ?? '',
      subtitle: section.subtitle,
      endsAt: endsAt,
      hasDays: false,
      isBeside: layout == ProductLayout.dealSplit,
      button: getTranslated('shop_the_deal', context) ?? '',
      onTap: () => const ThemeActionResolver().go(
          context,
          ThemeAction(
              type: 'product', id: product.id, slug: product.slug)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isSmall ? 260 : 320),
        child: LayoutBuilder(
          builder: (context, room) => SizedBox(
            height: LavkooProductCard.heightOf(
                context, LavkooLook.of(context), room.maxWidth,
                isLarge: true,
                hasAction: section.settings.flag('add_to_cart', true)),
            child: ProductWidget(
                productModel: product,
                margin: 0,
                productNameLine: 2,
                showCartButton: section.settings.flag('add_to_cart', true),
                style: ProductCardStyle.large),
          ),
        ),
      ),
    );
  }

  Widget _layout(ThemeSectionSchema section, List<Product> products) {
    final layout = productLayoutFor(section.type, section.variant);
    final goesOn = section.settings.flag('autoplay', false) &&
        products.length > 1 &&
        (layout == ProductLayout.rail || layout == ProductLayout.carousel);
    return LavkooLevelCards(
      hasShades: products.any(ProductWidget.offersShades),
      child: goesOn
          ? HeldByHand(
              goesOnByItself: true,
              isUnder: true,
              builder: (_) => _arranged(layout, section, products))
          : _arranged(layout, section, products),
    );
  }

  Widget _arranged(ProductLayout layout, ThemeSectionSchema section,
      List<Product> products) {
    final showCart = section.settings.flag('add_to_cart', true);
    return switch (layout) {
      ProductLayout.grid =>
        _Grid(section: section, products: products),
      ProductLayout.list => _List(products: products, showCart: showCart),
      ProductLayout.carousel => _Carousel(section: section, products: products),
      ProductLayout.spotlight =>
        _Spotlight(products: products, showCart: showCart),
      // A deal's own panel says what it is; its products stand under it in an ordinary row.
      _ =>
        ProductRail(
            products: products,
            showCart: showCart,
            settings: section.settings),
    };
  }
}

/// Every shape a row of products can take.
enum ProductLayout {
  rail,
  grid,
  list,
  carousel,
  spotlight,
  dealStrip,
  dealBanner,
  dealSplit,
  dealCard,
}

/// The shape a product section's display style asks for.
///
/// Most of these types share one vocabulary — rail, grid, list, carousel, spotlight — and two do
/// not. A flash deal speaks of strips and banners; a deal of the day, which is usually ONE product,
/// speaks of splits and cards. Both were read through the shared switch, which meant every style
/// they offer except `grid` fell through to the same rail while the website drew three different
/// things.
ProductLayout productLayoutFor(String type, String? variant) {
  return switch (type) {
    // A bundle is a set bought together; it is shown together, whatever else is set.
    'bundle' => ProductLayout.grid,
    'vendor_showcase' => variant == 'grid' ? ProductLayout.grid : ProductLayout.rail,
    'flash_deal' => switch (variant) {
        'grid' => ProductLayout.grid,
        'banner' => ProductLayout.dealBanner,
        _ => ProductLayout.dealStrip,
      },
    'deal_of_the_day' => switch (variant) {
        'card' => ProductLayout.dealCard,
        'banner' => ProductLayout.dealBanner,
        _ => ProductLayout.dealSplit,
      },
    _ => switch (variant) {
        'grid' => ProductLayout.grid,
        'list' => ProductLayout.list,
        'carousel' => ProductLayout.carousel,
        'spotlight' => ProductLayout.spotlight,
        _ => ProductLayout.rail,
      },
  };
}

/// A row of products on its way, in the measures it will have.
class ProductRailShimmer extends StatelessWidget {
  const ProductRailShimmer({super.key, this.hasAction = true});

  final bool hasAction;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: SizedBox(
          height: _railHeight(context, hasAction: hasAction),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
            itemCount: 4,
            separatorBuilder: (_, __) => const SizedBox(width: _railGap),
            itemBuilder: (_, __) => const SizedBox(
                width: _railCard, child: ProductShimmerItemWidget()),
          ),
        ),
      );
}

/// A deal on its way.
class _DealBones extends StatelessWidget {
  const _DealBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              SectionEdge.of(context), 0, SectionEdge.of(context), 18),
          child: LavkooBone(
              height: 236,
              outline: RoundOutline(LavkooLook.of(context).stageCorners)),
        ),
      );
}

/// A card of a row and the air after it: one and the most of a second across a phone, as on the
/// website.
const double _railCard = 214;
const double _railGap = 16;
const double _railStep = _railCard + _railGap;

double _railHeight(BuildContext context, {bool hasAction = true}) =>
    LavkooProductCard.heightOf(context, LavkooLook.of(context), _railCard,
        hasAction: hasAction);



/// A row is as high as its cards of [width]: what a photo and its words need at the size the reader
/// asked for.
double productRowHeight(BuildContext context, double width,
    {bool areLarge = false}) {
  const margin = Dimensions.paddingSizeExtraSmall * 2;

  return LavkooProductCard.heightOf(
          context, LavkooLook.of(context), width - margin,
          isLarge: areLarge) +
      margin;
}

/// One large card, [share] of the screen wide.
double _largeHeight(BuildContext context, double share) {
  final look = LavkooLook.of(context);

  final needed = LavkooProductCard.heightOf(
      context, look, MediaQuery.sizeOf(context).width * share,
      isLarge: true);
  return needed.clamp(360, 560);
}

/// The default: a horizontally scrolling row of cards, which goes on by itself where its merchant
/// asked for that and the customer's phone allows movement.
class ProductRail extends StatefulWidget {
  const ProductRail({
    super.key,
    required this.products,
    this.showCart = true,
    this.settings = ThemeSettings.empty,
  });


  final List<Product> products;
  final bool showCart;
  final ThemeSettings settings;

  @override
  State<ProductRail> createState() => _ProductRailState();
}

class _ProductRailState extends State<ProductRail> {
  final ScrollController _scroll = ScrollController();
  Timer? _timer;
  int _first = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _runOrRest();
  }

  @override
  void didUpdateWidget(ProductRail old) {
    super.didUpdateWidget(old);
    _runOrRest();
  }

  void _runOrRest() {
    _timer?.cancel();
    final settings = widget.settings;
    final motion = LavkooMotion.of(context);
    if (!settings.flag('autoplay', false) ||
        widget.products.length < 2 ||
        HeldByHand.of(context) ||
        !motion.allowsAutoplay ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _timer = Timer.periodic(
      Duration(
          milliseconds: settings.integer('interval', 4000).clamp(2000, 20000)),
      (_) => _goOn(),
    );
  }

  void _goOn() {
    if (!mounted || !_scroll.hasClients || !WhileInSight.of(context)) return;
    final place = _scroll.position;
    // A customer who is looking through the row themselves is not hurried along.
    if (place.isScrollingNotifier.value) return;
    final next = place.pixels + _railStep;
    _scroll.animateTo(
      place.pixels >= place.maxScrollExtent - 1
          ? 0
          : next.clamp(0, place.maxScrollExtent),
      duration: LavkooMotion.of(context).duration * 2,
      curve: Curves.easeOutCubic,
    );
  }

  bool _follow(ScrollNotification moved) {
    final first = (moved.metrics.pixels / _railStep)
        .round()
        .clamp(0, widget.products.length - 1);
    if (first != _first) setState(() => _first = first);
    return false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.products;
    final showDots =
        widget.settings.flag('pagination', false) && products.length > 1;
    final row = SizedBox(
      height: _railHeight(context, hasAction: widget.showCart),
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
            horizontal:
                SectionEdge.of(context)),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: _railGap),
        // A floating card's shadow falls outside its own row.
        clipBehavior: Clip.none,
        itemBuilder: (context, index) => SectionPart(
          index: index,
          child: SizedBox(
            width: _railCard,
            child: ProductWidget(
                productModel: products[index],
                margin: 0,
                showCartButton: widget.showCart),
          ),
        ),
      ),
    );
    if (!showDots) return row;

    return Column(mainAxisSize: MainAxisSize.min, children: [
      NotificationListener<ScrollNotification>(onNotification: _follow, child: row),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      ThemeCarouselDots(count: products.length, activeIndex: _first),
    ]);
  }
}

/// A fixed grid. The merchant's column count is capped at three — four product cards across a
/// phone leaves no room for a price and a name.
class _Grid extends StatelessWidget {
  const _Grid({required this.section, required this.products});


  final ThemeSectionSchema section;
  final List<Product> products;

  /// More than this, and a card has no room for its price.
  static const int _mostColumns = 4;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final width = MediaQuery.sizeOf(context).width;
    // The section's columns are of the website's page; a look has a phone's and a tablet's own,
    // and gives way to the number the merchant wrote for this very screen.
    final columns =
        section.settings.forScreen(context, 'columns')?.clamp(1, _mostColumns) ??
            look.layout.columnsAt(width);
    final showCart = section.settings.flag('add_to_cart', true);

    final side = SectionEdge.of(context);
    final gap = look.layout.gridGap;
    final cardWidth =
        (width - side * 2 - gap * (columns - 1)) / columns;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: side),
      clipBehavior: Clip.none,
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        childAspectRatio: 0.52,
        mainAxisExtent: LavkooProductCard.heightOf(context, look, cardWidth,
                hasAction: showCart),
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
      ),
      itemBuilder: (context, index) => SectionPart(
        index: index,
        child: ProductWidget(
            productModel: products[index],
            margin: 0,
            showCartButton: showCart),
      ),
    );
  }
}

/// One large card at a time, swiping — the builder's "carousel" style. Autoplay, interval and the
/// pagination dots come from the same settings the web honours.
class _Carousel extends StatefulWidget {
  const _Carousel({required this.section, required this.products});

  final ThemeSectionSchema section;
  final List<Product> products;

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  int _slide = 0;

  @override
  Widget build(BuildContext context) {
    final settings = widget.section.settings;
    final products = widget.products;
    final showDots = settings.flag('pagination', false) && products.length > 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionPart(
            child: WhileInSight(
                builder: (context) => CarouselSlider.builder(
          itemCount: products.length,
          itemBuilder: (context, index, _) => Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeExtraSmall),
            child: ProductWidget(
                productModel: products[index],
                showCartButton: settings.flag('add_to_cart', true),
                style: ProductCardStyle.large),
          ),
          options: CarouselOptions(
            height: _largeHeight(context, .62),
            viewportFraction: 0.62,
            enlargeCenterPage: true,
            enlargeFactor: 0.18,
            autoPlay: settings.flag('autoplay', false) &&
                !HeldByHand.of(context) &&
                products.length > 1 &&
                TickerMode.valuesOf(context).enabled &&
                LavkooMotion.of(context).allowsAutoplay,
            autoPlayInterval: Duration(
              milliseconds: settings.integer('interval', 4000).clamp(2000, 20000),
            ),
            enableInfiniteScroll: products.length > 2,
            onPageChanged:
                showDots ? (index, _) => setState(() => _slide = index) : null,
          ),
        ))),
        if (showDots) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          ThemeCarouselDots(count: products.length, activeIndex: _slide),
        ],
      ],
    );
  }
}

/// The first product large, the rest in a rail below — the builder's "spotlight" style, for a
/// section whose first pick is the point (a deal of the day, a hero product).
class _Spotlight extends StatelessWidget {
  const _Spotlight({required this.products, this.showCart = true});

  final List<Product> products;
  final bool showCart;

  @override
  Widget build(BuildContext context) {
    final rest = products.skip(1).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionPart(
            child: Padding(
          padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
          child: SizedBox(
            height: _largeHeight(context, 1),
            child: ProductWidget(
                productModel: products.first,
                productNameLine: 2,
                showCartButton: showCart,
                style: ProductCardStyle.large),
          ),
        )),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          ProductRail(products: rest, showCart: showCart),
        ],
      ],
    );
  }
}

/// A vertical list, for a rail the merchant wants read rather than scanned.
class _List extends StatelessWidget {
  const _List({required this.products, this.showCart = true});

  final List<Product> products;
  final bool showCart;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(
          horizontal: SectionEdge.of(context, Dimensions.paddingSizeSmall)),
      itemCount: products.length,
      itemBuilder: (context, index) => SectionPart(
        index: index,
        child: ProductWidget(
            productModel: products[index],
            showCartButton: showCart,
            style: ProductCardStyle.horizontal),
      ),
    );
  }
}

/// The mark of the brand a section is about, on the light plate its artwork was drawn for.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.brand});

  final ThemeSettings brand;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: 56,
          child: LavkooWindow(
            outline: RoundOutline.all(18),
            child: LavkooMarkPlate(
                name: brand.string('name') ?? '',
                mark: brand.string('image'),
                air: 7),
          ),
        ),
      );
}

/// The categories inside the one a section shows, each a way into it.
class _InnerCategories extends StatelessWidget {
  const _InnerCategories({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final inner = settings.flag('sub_categories', true)
        ? settings
            .part('showcase')
            .parts('sub_categories')
            .where((category) => category.string('name') != null)
            .toList(growable: false)
        : const <ThemeSettings>[];
    if (inner.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: Row(children: [
          for (final (index, category) in inner.indexed)
            Padding(
              padding: EdgeInsetsDirectional.only(start: index > 0 ? 8 : 0),
              child: LavkooChip(
                category.string('name')!,
                isOn: false,
                onTap: () => _actions.go(
                  context,
                  ThemeAction(
                    type: 'category',
                    id: category.integer('id', 0),
                    slug: category.string('slug'),
                    label: category.string('name'),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// The banner of the category a section shows, above the section's own heading.
class _CategoryBanner extends StatelessWidget {
  const _CategoryBanner({required this.section, required this.picture});

  /// The banner of [section], or null where it is about no category, or its category has none.
  static Widget? of(ThemeSectionSchema section) {
    final banner = section.settings.part('showcase').part('banner');
    final picture = banner.string('image_mobile') ?? banner.string('image');

    return section.type != 'category_showcase' ||
            picture == null ||
            !section.settings.flag('banner', true)
        ? null
        : _CategoryBanner(section: section, picture: picture);
  }

  final ThemeSectionSchema section;
  final String picture;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(edge, 0, edge, 18),
      child: _banner(
          context,
          section.settings.part('showcase').part('banner'),
          picture,
          BorderRadius.circular(
              edge == 0 ? 0 : ThemeStyle.of(context).bannerRadius)),
    );
  }

  /// The banner at the proportions it was drawn in, since it may carry its own words, with what the
  /// merchant wrote beside it on its foot.
  Widget _banner(BuildContext context, ThemeSettings banner, String picture,
      BorderRadius corners) {
    final style = ThemeStyle.of(context);
    final link = banner.string('link');
    final action = !banner.action.isNone
        ? banner.action
        : link == null
            ? section.viewAll
            : ThemeAction(type: 'url', url: link);
    final title = banner.string('title');
    final subtitle = banner.string('subtitle');
    final button = banner.string('button_text');
    final hasWords = title != null || subtitle != null || button != null;

    Widget line(String words, double size, FontWeight weight) => Text(words,
        textDirection: directionOf(words),
        textAlign: beginningOf(context),
        style: TextStyle(
            color: Colors.white,
            fontSize: size,
            height: 1.4,
            fontWeight: weight));

    final drawn = ClipRRect(
      borderRadius: corners,
      child: ColoredBox(
        // Where large letters need more room than the picture has.
        color: hasWords ? LavkooEmergingPicture.night : style.surface,
        child: Stack(
          alignment: AlignmentDirectional.bottomStart,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: 72,
                  maxHeight: MediaQuery.sizeOf(context).width * 1.2),
              child: Semantics(
                image: true,
                label: title ?? section.title,
                child: CustomImageWidget(
                    image: picture,
                    fit: BoxFit.fitWidth,
                    width: double.infinity),
              ),
            ),
            if (hasWords)
              ShadeUnderWords(
                reach: .5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null) line(title, 16, FontWeight.w700),
                      if (subtitle != null) line(subtitle, 13, FontWeight.w400),
                      if (button != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: line(button, 13, FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return !_actions.isNavigable(action)
        ? drawn
        : InkWell(
            borderRadius: corners,
            onTap: () => _actions.go(context, action),
            child: drawn,
          );
  }
}
