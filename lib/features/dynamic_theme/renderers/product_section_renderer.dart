import 'dart:async';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_item_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_shop_header.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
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

    // The flash deal's "show the deal's products" toggle: off means the countdown strip alone,
    // as the web renders it — and nothing at all once there is nothing to count to.
    if (!section.settings.flag('products', true)) {
      if (!showClock) return const SizedBox.shrink();
      return ThemeSectionShell(
        section: section,
        trailing: ThemeViewAll.forSection(section),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault),
          child: _DealCountdown(endsAt: endsAt),
        ),
      );
    }

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final response = controller.dataFor(section);
        if (response == null) _ensureDataRequested();

        final isOfAShop = section.type == 'vendor_showcase';
        final usualTitle = widget.usualTitle ??
            section.settings.part('brand').string('name');

        if (response == null || controller.isSectionLoading(section)) {
          return ThemeSectionShell(
            section: section,
            hasHeading: !isOfAShop,
            trailing: isOfAShop ? null : ThemeViewAll.forSection(section),
            usualTitle: usualTitle,
            child: Column(children: [
              if (isOfAShop) ThemeShopHeader(section: section),
              const _RailShimmer(),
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

        final Widget content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isOfAShop) ThemeShopHeader(section: section),
            if (section.type == 'category_showcase')
              SectionPart(child: _CategoryIntro(section: section)),
            if (showClock)
              Padding(
                padding: const EdgeInsets.only(
                  left: Dimensions.paddingSizeDefault,
                  right: Dimensions.paddingSizeDefault,
                  bottom: Dimensions.paddingSizeSmall,
                ),
                child:
                    _DealCountdown(endsAt: endsAt, onGradient: showClock),
              ),
            _layout(section, products),
          ],
        );

        final brand = section.settings.part('brand');

        return ThemeSectionShell(
          section: section,
          hasHeading: !isOfAShop,
          trailing: isOfAShop ? null : ThemeViewAll.forSection(section),
          hasParts: !showClock,
          usualTitle: usualTitle,
          mark: section.type == 'brand_showcase' &&
                  section.settings.flag('logo', true) &&
                  brand.string('image') != null
              ? _BrandMark(brand: brand)
              : null,
          // A deal with a live clock is the approved flash band: one
          // blue→magenta field carrying the countdown and the white cards.
          child: showClock
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeSmall),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: _flashOf(ThemeStyle.of(context).look),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                        vertical: Dimensions.paddingSizeSmall),
                    child: content,
                  ),
                )
              : content,
        );
      },
    );
  }

  /// The look's own colour going into its darkest, under the letters the look puts on it.
  static LinearGradient _flashOf(LavkooLook look) => LinearGradient(
        colors: [
          look.palette.primary,
          Color.lerp(look.palette.primary,
              look.isDark ? Colors.white : Colors.black, .22)!,
        ],
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
      );

  Widget _layout(ThemeSectionSchema section, List<Product> products) {
    final showCart = section.settings.flag('add_to_cart', true);
    // A best-selling source is a trending band: its first three cards wear the
    // approved ink «#1/#2/#3» rank pills.
    final bool trending =
        (section.source.endpoint ?? '').contains('best-selling') ||
            (section.source.endpoint ?? '').contains('best_selling');
    return switch (productLayoutFor(section.type, section.variant)) {
      ProductLayout.grid =>
        _Grid(section: section, products: products, trending: trending),
      ProductLayout.list => _List(products: products, showCart: showCart),
      ProductLayout.carousel => _Carousel(section: section, products: products),
      ProductLayout.spotlight =>
        _Spotlight(products: products, showCart: showCart),
      ProductLayout.rail =>
        _Rail(
            products: products,
            showCart: showCart,
            trending: trending,
            settings: section.settings),
    };
  }
}

/// Every shape a row of products can take.
enum ProductLayout { rail, grid, list, carousel, spotlight }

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
        'banner' => ProductLayout.spotlight,
        _ => ProductLayout.rail,
      },
    'deal_of_the_day' => switch (variant) {
        'card' => ProductLayout.grid,
        'banner' => ProductLayout.carousel,
        _ => ProductLayout.spotlight,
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

/// A placeholder shaped like the rail it replaces.
///
/// The app's grid shimmer is the wrong shape here — dropped into a rail's height it overflows,
/// which turns a loading state into a visible layout error. Matching the real cards' geometry is
/// also what stops the page jumping when the products arrive.
class _RailShimmer extends StatelessWidget {
  const _RailShimmer();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _railHeight(context),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
        itemCount: 4,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(right: Dimensions.paddingSizeSmall),
          child: const SizedBox(width: 160, child: ProductShimmerItemWidget()),
        ),
      ),
    );
  }
}

const double _railCardWidth = 174;

double _railHeight(BuildContext context) =>
    productRowHeight(context, _railCardWidth);

/// A row is as high as its cards of [width]: what a photo and its words need at the size the reader asked for.
double productRowHeight(BuildContext context, double width) {
  final look = LavkooLook.of(context);

  const margin = Dimensions.paddingSizeExtraSmall * 2;
  return LavkooProductCard.heightOf(
          context, look, width - margin) +
      margin;
}

/// One large card, [share] of the screen wide.
double _largeHeight(BuildContext context, double share) {
  final look = LavkooLook.of(context);

  final needed = LavkooProductCard.heightOf(
      context, look, MediaQuery.sizeOf(context).width * share);
  return needed.clamp(360, 470);
}

/// The default: a horizontally scrolling row of cards, which goes on by itself where its merchant
/// asked for that and the customer's phone allows movement.
class _Rail extends StatefulWidget {
  const _Rail({
    required this.products,
    this.showCart = true,
    this.trending = false,
    this.settings = ThemeSettings.empty,
  });

  final bool trending;

  final List<Product> products;
  final bool showCart;
  final ThemeSettings settings;

  @override
  State<_Rail> createState() => _RailState();
}

class _RailState extends State<_Rail> {
  final ScrollController _scroll = ScrollController();
  Timer? _timer;
  int _first = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _runOrRest();
  }

  @override
  void didUpdateWidget(_Rail old) {
    super.didUpdateWidget(old);
    _runOrRest();
  }

  void _runOrRest() {
    _timer?.cancel();
    final settings = widget.settings;
    final motion = LavkooMotion.of(context);
    if (!settings.flag('autoplay', false) ||
        widget.products.length < 2 ||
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
    final next = place.pixels + _railCardWidth;
    _scroll.animateTo(
      place.pixels >= place.maxScrollExtent - 1
          ? 0
          : next.clamp(0, place.maxScrollExtent),
      duration: LavkooMotion.of(context).duration * 2,
      curve: Curves.easeOutCubic,
    );
  }

  bool _follow(ScrollNotification moved) {
    final first = (moved.metrics.pixels / _railCardWidth)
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
      height: _railHeight(context),
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
            horizontal:
                SectionEdge.of(context, Dimensions.paddingSizeSmall)),
        itemCount: products.length,
        // A floating card's shadow falls outside its own row.
        clipBehavior: Clip.none,
        itemBuilder: (context, index) => SectionPart(
          index: index,
          child: SizedBox(
            width: _railCardWidth,
            child: ProductWidget(
                productModel: products[index],
                showCartButton: widget.showCart,
                rank: widget.trending && index < 3 ? index + 1 : null),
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
  const _Grid({required this.section, required this.products, this.trending = false});

  final bool trending;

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
            showCartButton: showCart,
            rank: trending && index < 3 ? index + 1 : null),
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
          _Rail(products: rest, showCart: showCart),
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
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: style.look.innerCorners,
        border: Border.all(color: style.border),
      ),
      child: ExcludeSemantics(
        child: CustomImageWidget(
            image: brand.string('image')!, fit: BoxFit.contain),
      ),
    );
  }
}

/// What a category says of itself above its products: its own banner, and the categories inside it.
class _CategoryIntro extends StatelessWidget {
  const _CategoryIntro({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final showcase = settings.part('showcase');
    final banner = showcase.part('banner');
    final picture = banner.string('image_mobile') ?? banner.string('image');
    final inner = settings.flag('sub_categories', true)
        ? showcase
            .parts('sub_categories')
            .where((category) => category.string('name') != null)
            .toList(growable: false)
        : const <ThemeSettings>[];
    final hasBanner = settings.flag('banner', true) && picture != null;
    if (!hasBanner && inner.isEmpty) return const SizedBox.shrink();

    final edge = SectionEdge.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasBanner)
          Padding(
            padding: EdgeInsets.fromLTRB(edge, 0, edge, 12),
            child: _banner(context, banner, picture,
                BorderRadius.circular(edge == 0 ? 0 : style.bannerRadius)),
          ),
        if (inner.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.paddingSizeDefault),
              child: Row(children: [
                for (final category in inner)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      label: Text(category.string('name')!),
                      labelStyle: TextStyle(
                          color: style.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                      backgroundColor: style.surface,
                      side: BorderSide(color: style.border),
                      shape: const StadiumBorder(),
                      onPressed: () => _actions.go(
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
          ),
      ],
    );
  }

  /// The banner at the proportions it was drawn in, since it carries its own words, with what the
  /// merchant wrote beside it under it.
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

    final drawn = ClipRRect(
      borderRadius: corners,
      child: ColoredBox(
        color: style.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            if (title != null || subtitle != null || button != null)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title,
                          textDirection: directionOf(title),
                          style: TextStyle(
                              color: style.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(subtitle,
                          textDirection: directionOf(subtitle),
                          style:
                              TextStyle(color: style.mutedText, fontSize: 13)),
                    if (button != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(button,
                            style: TextStyle(
                                color: style.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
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

/// The clock that makes a flash deal a flash deal.
///
/// The web draws one; the app was showing the same section as an ordinary product rail — the one
/// piece of information that creates the urgency was the piece missing. Ticks itself, kills its
/// own timer, and quietly disappears the second the deal is over.
class _DealCountdown extends StatefulWidget {
  const _DealCountdown({required this.endsAt, this.onGradient = false});

  final DateTime endsAt;

  /// True when the strip already sits on the flash-gradient field — it goes
  /// transparent instead of stacking a second gradient.
  final bool onGradient;

  @override
  State<_DealCountdown> createState() => _DealCountdownState();
}

class _DealCountdownState extends State<_DealCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.endsAt.difference(DateTime.now());
    if (left.isNegative) return const SizedBox.shrink();

    final style = ThemeStyle.of(context);
    final ink = style.look.palette.onPrimary;
    final days = left.inDays;
    final units = <String>[
      if (days > 0) days.toString().padLeft(2, '0'),
      (left.inHours % 24).toString().padLeft(2, '0'),
      (left.inMinutes % 60).toString().padLeft(2, '0'),
      (left.inSeconds % 60).toString().padLeft(2, '0'),
    ];

    // The urgency band the big marketplaces taught every shopper to read: a saturated strip,
    // a bolt, "ends in", and white tabular digits in dark cells. Quiet chips do not say HURRY.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: widget.onGradient
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  style.primary,
                  Color.lerp(style.primary, Colors.black, .25)!
                ],
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ink.withValues(alpha: .22),
            ),
            child: Icon(Icons.bolt_rounded, size: 17, color: ink),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              getTranslated('ends_in', context) ?? 'Ends in',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                letterSpacing: .2,
              ),
            ),
          ),
          for (var index = 0; index < units.length; index++) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(':',
                    style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: ink.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                units[index],
                style: TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
