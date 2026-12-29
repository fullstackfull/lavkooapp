import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/banner_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/lavkoo_hero.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/screen_head.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/held_by_hand.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_fitting_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

// ── حجم بانرات الرئيسية (عدّل من هون بس) ───────────────────────────────────────
/// الهامش الجانبي للبانرات (كان 15). أقل = المستطيلات أعرض.
const double _kBannerSidePadding = 6;

/// المسافة بين المستطيلات (كانت 12 أو قيمة السيرفر). أقل = المستطيلات أكبر.
const double _kBannerGap = 6;

/// نسبة العرض/الطول الافتراضية (كانت 16/9 ≈ 1.78). أقل = المستطيل أطول وأكبر.
const double _kBannerRatio = 1.6;

/// عدد المستطيلات الكاملة الظاهرة بالشاشة.
const int _kBannerColumns = 2;

/// كم يظهر من المستطيل التالي (0.33 = تلته تقريباً). صفر = ما بيبين شي منه.
const double _kBannerPeek = 0.30;
// ────────────────────────────────────────────────────────────────────────────────

/// Every banner arrangement the builder offers, drawn from one card list.
///
/// Six section types share this renderer because they are the same content in different geometry:
/// the server has already merged each card with its live Banner Setup row, resolved the image for
/// this breakpoint and turned the merchant's link into a typed action. What is left is layout, and
/// layout is a parameter — which is why adding a seventh arrangement will not need a seventh
/// renderer.
class BannerSectionRenderer extends SectionRenderer {
  const BannerSectionRenderer();

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  List<String> get types => const [
    'hero_banner',
    'promotional_banner',
    'split_banner',
    'banner_mosaic',
    'banner_strip',
    'store_banner',
  ];

  /// A banner section with no card is an empty padded band, which reads on a page as a bug. The
  /// merchant sees why in the builder's readiness panel; the shopper simply never sees the band.
  @override
  bool canRender(ThemeSectionSchema section) =>
      (section.cards?.isNotEmpty ?? false);

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    final cards = section.cards!;

    if (HeadOfThePage.of(context) case final page?) {
      return ScreenHead(
        page: page,
        card: cards.single,
        isAtTheEnd: _placeOf(section) == AlignmentDirectional.bottomEnd,
        height: page.height,
        picture: PictureTile(
            section: section,
            card: cards.single,
            radius: 0,
            overlayText: false,
            isBare: true),
      );
    }

    // From the context, where a section with a look of its own puts it.
    final look = LavkooLook.of(context);
    if (section.type == 'hero_banner' || LavkooLead.of(context) != null) {
      return ThemeSectionShell(
        section: section,
        hasHeading: _placeOf(section) == null,
        child: LavkooHero(
          look: look,
          section: section,
          isTappable: _tappable,
          onTap: (card) => _tap(context, card),
        ),
      );
    }

    final Widget body = switch (bannerLayoutFor(section.type, section.variant,
        display: section.settings.string('display'))) {
      BannerLayout.carousel => WhileInSight(
          builder: (_) => _Carousel(section: section, cards: cards)),
      BannerLayout.strip => _Strip(section: section, cards: cards),
      BannerLayout.mosaic =>
        _Mosaic(section: section, cards: _asOnThisScreen(context, cards)),
      BannerLayout.split => _Splits(section: section, cards: cards),
      BannerLayout.rail => _Row(section: section, cards: cards),
      BannerLayout.swipe => _Row(
          section: section,
          cards: _asOnThisScreen(context, cards),
          paged: true),
      BannerLayout.overlap =>
          _Row(section: section, cards: cards, stagger: true),
    // كانت شبكة ثابتة؛ صارت صف أفقي: مستطيلين كاملين + جزء من الثالث
      BannerLayout.grid => _Row(section: section, cards: cards),
    };

    final isOneByOne = body is WhileInSight;
    final moves = cards.any((card) => card.frames.length > 1) ||
        isOneByOne &&
            section.settings.flag('autoplay', true) &&
            cards.length > 1;

    return ThemeSectionShell(
      section: section,
      // What is one drawing arrives as one; what stands in a row arrives piece by piece.
      hasParts: body is _Row && !body.paged || body is _Splits,
      // Words that were given a side of the picture are not written over it as well.
      hasHeading: _placeOf(section) == null,
      child: moves
          ? HeldByHand(
              goesOnByItself: true, isUnder: !isOneByOne, builder: (_) => body)
          : body,
    );
  }

  /// The colour the builder starts the letters on a photo in.
  static const String _untouchedInk = '#ffffff';

  /// How high [section] stands as the head of a screen of the app, or null where it is a banner in the page.
  ///
  /// It is the head where it says what the page is and does nothing else: one still picture with a heading at its side. One that leads
  /// somewhere, or that its merchant gave a look or a room of its own, stays a banner.
  static double? headOfAPage(BuildContext context, ThemeSectionSchema section) {
    if (!_isAHead(LavkooLook.of(context), section)) return null;
    final settings = section.settings;

    return ScreenHead.heightOf(settings.forScreen(context, 'height') ??
        settings.integer('height', 260));
  }

  static bool _isAHead(LavkooLook page, ThemeSectionSchema section) {
    final settings = section.settings;
    final card = section.cards?.singleOrNull;

    return card != null &&
        card.title != null &&
        card.frames.length == 1 &&
        card.badge == null &&
        card.buttonText == null &&
        (card.textColor ?? _untouchedInk).toLowerCase() == _untouchedInk &&
        !_tappable(card) &&
        _placeOf(section) != null &&
        page.components.hero != LookHero.editorial &&
        ThemeSectionShell.isBare(settings) &&
        page ==
            page.forSection(
                scheme: settings.string('section_scheme'),
                glass: settings.string('section_glass'),
                imageRatio: settings.string('image_ratio'));
  }

  /// What the header of a page stands over where [section] is the first part of the page and its
  /// picture reaches up behind it; null for one that begins under the header.
  ///
  /// [isACover] is a page its merchant composed, which one strip with a single picture opens as well.
  static LavkooLook? leadingLook(LavkooLook page, ThemeSectionSchema section,
      {bool isACover = false}) {
    final settings = section.settings;
    final cards = section.cards ?? const [];
    final hasHeading = _placeOf(section) == null &&
        (section.title ?? section.eyebrow ?? section.subtitle) != null;
    if (cards.isEmpty || hasHeading || !ThemeSectionShell.isBare(settings)) {
      return null;
    }

    final look = page.forSection(
      scheme: settings.string('section_scheme'),
      glass: settings.string('section_glass'),
      imageRatio: settings.string('image_ratio'),
    );
    final isAHero = section.type == 'hero_banner' ||
        isACover && section.type == 'banner_strip' && cards.length == 1;
    if (isAHero) {
      return switch (HeroStyle.of(section, look)) {
        HeroStyle.editorial || HeroStyle.split => null,
        HeroStyle.stage => look,
        _ => look.night,
      };
    }

    // One banner alone, without a picture its merchant cut for a place in the page.
    return look.components.hero != LookHero.editorial &&
            const {'promotional_banner', 'store_banner'}
                .contains(section.type) &&
            cards.length == 1 &&
            cards.single.frames.isEmpty &&
            cards.single.background == null
        ? look.night
        : null;
  }

  /// [cards] with those their merchant wants first on a phone before the others there.
  static List<ThemeCard> _asOnThisScreen(
          BuildContext context, List<ThemeCard> cards) =>
      MediaQuery.sizeOf(context).width < 768 && cards.any(_isFirstOnAPhone)
          ? [
              ...cards.where(_isFirstOnAPhone),
              ...cards.where((card) => !_isFirstOnAPhone(card)),
            ]
          : cards;

  static bool _isFirstOnAPhone(ThemeCard card) =>
      card.settings.flag('first_on_phone', false);

  static void _tap(BuildContext context, ThemeCard card) {
    // Counted before the navigation: a banner placed by the theme builder is the same banner row
    // the merchant edits in Banner Setup, and its clicks belong in the same report.
    AnalyticsReporter.bannerClicked(card.bannerId);
    _actions.go(context, card.action);
  }

  static bool _tappable(ThemeCard card) => _actions.isNavigable(card.action);
}

/// Every arrangement this renderer can draw.
enum BannerLayout { carousel, strip, mosaic, split, grid, rail, swipe, overlap }

/// The arrangement a banner section's chosen style asks for.
///
/// Three of these types have no choice at all — a hero is a slideshow, a strip is a strip — and two
/// offer six and four. Reading all five through one loose switch is how `swipe` and `overlap`
/// ended up drawing the same grid as `tiles`: the value arrived, matched nothing, and fell through
/// silently while the web honoured it.
BannerLayout bannerLayoutFor(String type, String? variant, {String? display}) {
  return switch (type) {
    'hero_banner' => BannerLayout.carousel,
    'banner_strip' => BannerLayout.strip,
  // The mosaic's one choice lives in `display`, not `style` — the web offers the same
  // tiles as a swipeable row, and the app follows it there.
    'banner_mosaic' =>
    display == 'swipe' ? BannerLayout.swipe : BannerLayout.mosaic,
    'store_banner' => switch (variant) {
      'grid' => BannerLayout.grid,
      'mosaic' => BannerLayout.mosaic,
      'strip' => BannerLayout.strip,
      'split' => BannerLayout.split,
      'swipe' => BannerLayout.swipe,
      _ => BannerLayout.carousel,
    },
    'promotional_banner' => switch (variant) {
      'rail' => BannerLayout.rail,
      'overlap' => BannerLayout.overlap,
      'swipe' => BannerLayout.swipe,
      _ => BannerLayout.grid,
    },
    'split_banner' => BannerLayout.split,
    _ => BannerLayout.grid,
  };
}

/// A row of banners read sideways.
///
/// Three of the builder's styles are this shape and differ in how it moves: a rail scrolls freely,
/// a swipe settles one banner at a time, and an overlap staggers them so the row reads as a
/// composition rather than a table. They are one widget because they are one idea with three
/// physics, and three widgets would drift apart on the next change to a card.
class _Row extends StatelessWidget {
  const _Row({
    required this.section,
    required this.cards,
    this.paged = false,
    this.stagger = false,
  });

  final ThemeSectionSchema section;
  final List<ThemeCard> cards;
  final bool paged;
  final bool stagger;

  @override
  Widget build(BuildContext context) {
    // العرض الحقيقي المتاح للصف (مو عرض الشاشة): إذا الصفحة حاطة هوامش حوالين السكشن،
    // حساب العرض من الشاشة بيطلّع جزء أكبر من المستطيل الثالث.
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return _buildRow(context, available);
      },
    );
  }

  Widget _buildRow(BuildContext context, double width) {
    final settings = section.settings;
    final radius = ThemeStyle.of(context).bannerRadius;
    // More of them than two a row are read one after another on the website's phone, each large
    // enough for its words, unless the merchant chose how many a phone shows.
    final isMany = section.type == 'promotional_banner' &&
        settings.forScreen(context, 'columns') == null &&
        settings.integer('columns', 2) > 2;
    // What the merchant moved for this section stands before the measures at the top of this file.
    final gap = settings
            .moved('gap', untouched: section.type == 'store_banner' ? 16 : 24)
            ?.clamp(0, 48)
            .toDouble() ??
        (isMany ? 12 : _kBannerGap);
    final overlay = settings.flag('overlay', true);
    final side = isMany
        ? SectionEdge.of(context)
        : SectionEdge.of(context, _kBannerSidePadding);

    // A paged row shows one banner; a free rail shows the next one peeking, which is what tells a
    // shopper it moves at all.
    // Where there is no next one to show, the ones there are fill the row: a banner alone never stands beside an empty half.
    final columns =
        settings.forScreen(context, 'columns')?.clamp(1, 4) ?? _kBannerColumns;
    final cardWidth = paged || cards.length == 1
        ? width - side * 2
        : isMany
            ? (width - side * 2) * .74
            : cards.length <= columns
                ? (width - side * 2 - gap * (cards.length - 1)) / cards.length
                : (width - side - gap * columns) / (columns + _kBannerPeek);
    final ratio = switch (settings.string('ratio')) {
      'square' => 1.0,
      'portrait' => 0.75,
      _ => isMany ? 16 / 9 : _kBannerRatio,
    };
    final asked = section.type == 'store_banner'
        ? settings.forScreen(context, 'height')
        : settings.moved('height', untouched: 240);
    var height = (paged ? null : asked?.clamp(90, 480).toDouble()) ??
        cardWidth / ratio + (stagger ? 18 : 0);
    if (paged) {
      // The merchant's swipe-row height is honoured the way the hero honours its own: as a
      // ceiling, so the web's 240 does not dictate a phone's proportions but a short row stays
      // short on both surfaces.
      height = math.min(
          height, settings.integer('height', 240).clamp(90, 400).toDouble());
    }

    if (paged) {
      // A real PageView: PageScrollPhysics on a ListView snaps by VIEWPORT width while the items
      // are card-wide, so every swipe drifted a little further off the card until banners sat
      // half out of frame. The fraction makes page extent and card extent the same thing.
      final fraction = ((cardWidth + gap) / width).clamp(0.5, 1.0);

      return SizedBox(
        height: height,
        child: PageView.builder(
          controller: PageController(viewportFraction: fraction),
          padEnds: false,
          itemCount: cards.length,
          itemBuilder: (context, index) => Padding(
            padding: EdgeInsets.only(
              left: side,
              right: index == cards.length - 1 ? side : 0,
            ),
            child: PictureTile(
                section: section,
                card: cards[index],
                radius: radius,
                overlayText: overlay,
                rotateMs: section.settings.integer('rotate_ms', 4000)),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: side),
        itemCount: cards.length,
        separatorBuilder: (_, __) => SizedBox(width: gap),
        itemBuilder: (context, index) => Padding(
          // The stagger: every other card drops, so the row has a rhythm instead of a baseline.
          padding: EdgeInsets.only(top: stagger && index.isOdd ? 18 : 0),
          child: SectionPart(
              index: index,
              child: SizedBox(
            width: cardWidth,
            child: PictureTile(
              section: section,
              card: cards[index],
              radius: radius,
              overlayText: overlay,
              rotateMs: section.settings.integer('rotate_ms', 4000),
            ),
          )),
        ),
      ),
    );
  }
}

/// The full-width slideshow. Autoplay and interval come from the section's settings, so a merchant
/// can slow a busy hero down without a release.
class _Carousel extends StatefulWidget {
  const _Carousel({required this.section, required this.cards});

  final ThemeSectionSchema section;
  final List<ThemeCard> cards;

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  int _slide = 0;

  @override
  Widget build(BuildContext context) {
    final settings = widget.section.settings;
    final cards = widget.cards;

    // The builder stores the web's pixel height; a phone is much narrower, so it is treated as a
    // ceiling rather than a target and the real height comes from the screen width. Half the width
    // is the 2:1 shape Banner Setup asks merchants to upload their phone image in. The floor
    // yields when the merchant's ceiling sits below it — clamp THROWS when its bounds cross, and
    // a height of 100 in the builder was taking the whole home page down with an ArgumentError.
    final maxHeight = settings.integer('height', 420).clamp(90, 420).toDouble();
    final minHeight = math.min(120.0, maxHeight);
    // final height = (MediaQuery.sizeOf(context).width * 0.5).clamp(minHeight, maxHeight);
// 0.71 تتطابق مع نسبة صورتك (554  781 ≈ 0.71)
    final height = (MediaQuery.sizeOf(context).width * 0.71).clamp(minHeight, maxHeight);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            CarouselSlider.builder(
              itemCount: cards.length,
              itemBuilder: (context, index, _) => PictureTile(
                section: widget.section,
                card: cards[index],
                radius: ThemeStyle.of(context).bannerRadius,
                overlayText: true,
                rotateMs: widget.section.settings.integer('rotate_ms', 4000),
              ),
              options: CarouselOptions(
                height: height,
                // Edge to edge, like the storefront's hero. Peeking at the next slide cost every
                // slide about 8% of the screen and made the main banner look inset on a phone.
                viewportFraction: 1,
                autoPlay: settings.flag('autoplay', true) &&
                    !HeldByHand.of(context) &&
                    cards.length > 1 &&
                    TickerMode.valuesOf(context).enabled &&
                    LavkooMotion.of(context).allowsAutoplay,
                autoPlayInterval: Duration(
                  milliseconds: settings.integer('interval', 5000).clamp(2000, 20000),
                ),
                enableInfiniteScroll: cards.length > 1,
                onPageChanged: (index, _) => setState(() => _slide = index),
              ),
            ),
            // ON the image, where every marketplace hero puts them: the page keeps its rhythm
            // (no extra band under the banner) and the dots inherit the scrim's legibility.
            if (cards.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ThemeCarouselDots(
                  count: cards.length,
                  activeIndex: _slide,
                  onImage: true,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A horizontally scrolling row — used where the web shows a wide strip that would squash on a
/// phone. Scrolling keeps every card legible instead of shrinking all of them.
class _Strip extends StatelessWidget {
  const _Strip({required this.section, required this.cards});

  final ThemeSectionSchema section;
  final List<ThemeCard> cards;

  @override
  Widget build(BuildContext context) {
    final radius = ThemeStyle.of(context).bannerRadius;
    final page = MediaQuery.sizeOf(context).width;
    final side = SectionEdge.of(context);
    // One card has nothing after it to give a glimpse of.
    final width = cards.length == 1 ? page - side * 2 : page * 0.75;
    // A strip of the page is as high as its merchant made it, though never higher than a phone's
    // page has room to show whole.
    final height = section.settings.forScreen(context, 'height') ??
        (section.type == 'banner_strip'
            ? math.min(
                section.settings.integer('height', 320), (page * 1.2).round())
            : null);

    return SizedBox(
      height: height?.clamp(120, 640).toDouble() ?? width * 0.42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        itemCount: cards.length,
        separatorBuilder: (_, __) =>
            SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) => SizedBox(
          width: width,
          child: PictureTile(
              section: section,
              card: cards[index],
              radius: side == 0 ? 0 : radius,
              overlayText: true,
              rotateMs: section.settings.integer('rotate_ms', 4000)),
        ),
      ),
    );
  }
}

/// The mosaic: one lead tile and a column of smaller ones. On a phone the web's arbitrary spans
/// collapse to this fixed pairing, because anything denser stops being tappable.
///
/// Where the merchant gave the tiles shapes of their own, or there are more of them than the
/// pairing holds, they are laid two across as the website lays them on a phone.
class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.section, required this.cards});

  final ThemeSectionSchema section;
  final List<ThemeCard> cards;

  @override
  Widget build(BuildContext context) {
    final radius = ThemeStyle.of(context).bannerRadius;
    final gap = section.settings.integer('gap', 12).clamp(0, 32).toDouble();
    final side = SectionEdge.of(context);

    if (cards.length > 3 ||
        section.settings.string('words_place') == 'below' ||
        cards.any((card) =>
            card.span != 'small' ||
            BannerSectionRenderer._isFirstOnAPhone(card))) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: _spans(context, radius: radius, gap: gap),
      );
    }

    if (cards.length == 1) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: PictureTile(
              section: section,
              card: cards.first,
              radius: radius,
              overlayText: true,
              rotateMs: section.settings.integer('rotate_ms', 4000)),
        ),
      );
    }

    final lead = cards.first;
    final rest = cards.skip(1).take(2).toList(growable: false);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: SizedBox(
        height: section.settings
                .forScreen(context, 'height')
                ?.clamp(120, 480)
                .toDouble() ??
            MediaQuery.sizeOf(context).width * 0.62,
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: PictureTile(
                  section: section,
                  card: lead,
                  radius: radius,
                  overlayText: true,
                  rotateMs: section.settings.integer('rotate_ms', 4000)),
            ),
            SizedBox(width: gap),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  for (var index = 0; index < rest.length; index++) ...[
                    if (index > 0) SizedBox(height: gap),
                    Expanded(
                      child: PictureTile(
                        section: section,
                        card: rest[index],
                        radius: radius,
                        overlayText: true,
                        rotateMs: section.settings.integer('rotate_ms', 4000),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The tiles in the shapes they were given: two small ones beside each other, a tall one beside
  /// two, a wide one alone.
  Widget _spans(BuildContext context,
      {required double radius, required double gap}) {
    final settings = section.settings;
    final row = (settings.forScreen(context, 'height')?.toDouble() ??
            settings.integer('height', 240))
        .clamp(120, 480)
        .toDouble();
    double high(int rows) => row * rows + gap * (rows - 1);

    Widget tile(ThemeCard card) => PictureTile(
          section: section,
          card: card,
          radius: radius,
          overlayText: true,
          rotateMs: settings.integer('rotate_ms', 4000),
        );
    int rowsOf(ThemeCard card) =>
        card.span == 'tall' || card.span == 'large' ? 2 : 1;

    final bands = <Widget>[];
    var sides = (<ThemeCard>[], <ThemeCard>[]);
    int filled(List<ThemeCard> side) =>
        side.fold(0, (rows, card) => rows + rowsOf(card));

    void finish() {
      final (one, other) = sides;
      if (one.isEmpty) return;
      final rows = math.max(filled(one), filled(other));
      Widget column(List<ThemeCard> cards) => Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, card) in cards.indexed) ...[
                  if (index > 0) SizedBox(height: gap),
                  Expanded(flex: rowsOf(card), child: tile(card)),
                ],
              ],
            ),
          );
      bands.add(SizedBox(
        height: high(rows),
        child: Row(children: [
          column(one),
          if (other.isNotEmpty) ...[SizedBox(width: gap), column(other)],
        ]),
      ));
      sides = ([], []);
    }

    final isPhone = MediaQuery.sizeOf(context).width < 768;
    for (final card in cards) {
      if (const {'wide', 'large', 'strip'}.contains(card.span) ||
          isPhone && BannerSectionRenderer._isFirstOnAPhone(card)) {
        finish();
        bands.add(SizedBox(
            width: double.infinity,
            height: high(rowsOf(card)),
            child: tile(card)));
        continue;
      }
      final (one, other) = sides;
      (filled(one) <= filled(other) ? one : other).add(card);
      if (filled(sides.$1) == filled(sides.$2)) finish();
    }
    finish();

    return Column(children: [
      for (final (index, band) in bands.indexed) ...[
        if (index > 0) SizedBox(height: gap),
        band,
      ],
    ]);
  }
}

/// Pictures with their words beside them: under them on a phone, where half a page is too narrow for
/// either, and at their side on a tablet.
class _Splits extends StatelessWidget {
  const _Splits({required this.section, required this.cards});

  final ThemeSectionSchema section;
  final List<ThemeCard> cards;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final gap = section.type == 'split_banner'
        ? math.max(_kBannerGap, settings.integer('gap', 0).clamp(0, 80).toDouble())
        : _kBannerGap;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(children: [
        for (final (index, card) in cards.indexed) ...[
          if (index > 0) SizedBox(height: gap),
          SectionPart(index: index, child: _Split(section: section, card: card)),
        ],
      ]),
    );
  }
}

class _Split extends StatelessWidget {
  const _Split({required this.section, required this.card});

  final ThemeSectionSchema section;
  final ThemeCard card;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final style = ThemeStyle.of(context);
    final look = style.look;
    final page = MediaQuery.sizeOf(context).width;
    final isWide = page >= 600;
    final corners = BorderRadius.circular(
        SectionEdge.of(context, 1) == 0 ? 0 : look.glass.radius * 1.15);
    final hasWords = card.title != null ||
        card.subtitle != null ||
        card.eyebrow != null ||
        card.buttonText != null;

    final height = (settings.forScreen(context, 'height') ??
            (isWide
                ? math.min(settings.integer('height', 460), 460)
                : math.min(settings.integer('height', 460), page.round())))
        .clamp(120, 900)
        .toDouble();
    final picture = PictureTile(
      section: section,
      card: card,
      radius: 0,
      overlayText: false,
      isBare: true,
      rotateMs: settings.integer('rotate_ms', 4000),
    );
    if (!hasWords) {
      return ClipRRect(
          borderRadius: corners, child: SizedBox(height: height, child: picture));
    }

    final asked = style.color(card.background);
    final isGlass = settings.string('section_glass') == 'glass';
    final isTappable = BannerSectionRenderer._tappable(card);
    final onTap =
        isTappable ? () => BannerSectionRenderer._tap(context, card) : null;
    Widget words(Color ground) => Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(26),
            child: _SplitWords(
              card: card,
              ink: ThemeStyle.of(context).inkOn(ground),
              quiet: asked == null ? ThemeStyle.of(context).mutedText : null,
              onTap: onTap,
            ),
          ),
        );

    final whole = ClipRRect(
      borderRadius: corners,
      child: isWide || isGlass
          ? _besideOrUnder(context, picture,
              height: height,
              ground: asked ?? look.palette.surfaceAlt,
              isWide: isWide,
              isGlass: isGlass,
              words: words)
          : _emerging(picture, height: height, asked: asked, words: words),
    );
    if (!isTappable) return whole;

    return Semantics(
      container: true,
      child: InkWell(borderRadius: corners, onTap: onTap, child: whole),
    );
  }

  /// The picture and its words on one ground, where the one goes over into the other: the colour the
  /// merchant chose for the card, or the night.
  Widget _emerging(Widget picture,
      {required double height,
      required Color? asked,
      required Widget Function(Color ground) words}) {
    const under = 34.0;
    Widget on(Color ground) => LavkooEmergingPicture(
          free: height - under,
          under: under,
          ground: ground,
          picture: picture,
          words: words(ground),
        );

    return asked == null
        ? SectionNight(child: on(LavkooEmergingPicture.night))
        : on(asked);
  }

  Widget _besideOrUnder(BuildContext context, Widget picture,
      {required double height,
      required Color ground,
      required bool isWide,
      required bool isGlass,
      required Widget Function(Color ground) words}) {
    final shown = SizedBox(height: height, child: picture);
    final body = isGlass
        ? LavkooGlass(
            look: ThemeStyle.of(context).look,
            place: GlassPlace.hero,
            corners: BorderRadius.zero,
            child: words(ground))
        : ColoredBox(color: ground, child: words(ground));
    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [shown, body],
      );
    }

    return ColoredBox(
      color: ground,
      child: Row(
        textDirection: card.settings.string('media_side') == 'end'
            ? _turned(Directionality.of(context))
            : null,
        children: [
          Expanded(child: shown),
          Expanded(
            child: Directionality(
              textDirection: Directionality.of(context),
              child: body,
            ),
          ),
        ],
      ),
    );
  }

  static TextDirection _turned(TextDirection way) =>
      way == TextDirection.ltr ? TextDirection.rtl : TextDirection.ltr;
}

class _SplitWords extends StatelessWidget {
  const _SplitWords({
    required this.card,
    required this.ink,
    required this.quiet,
    required this.onTap,
  });

  final ThemeCard card;
  final Color ink;

  /// The look's own quiet letters, or null on a ground the merchant chose.
  final Color? quiet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final soft = quiet ?? ink;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (card.eyebrow case final eyebrow?)
          Text(eyebrow,
              textDirection: directionOf(eyebrow),
              textAlign: beginningOf(context),
              style: TextStyle(
                  color: quiet == null ? soft : look.garden.sandText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
        if (card.title case final title?)
          LavkooHeadline(title, size: 30, maxLines: 3, color: ink),
        if (card.subtitle case final subtitle?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(subtitle,
                textDirection: directionOf(subtitle),
                textAlign: beginningOf(context),
                style: TextStyle(
                    color: soft,
                    fontSize: 14,
                    height: look.typography.lineHeight)),
          ),
        if (onTap != null || card.buttonText != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: IntrinsicWidth(
              child: LavkooButton(
                look: look,
                label:
                    card.buttonText ?? getTranslated('discover', context) ?? '',
                onTap: onTap ?? () {},
                air: 24,
              ),
            ),
          ),
      ],
    );
  }
}

/// The side of a strip its merchant moved the words to, where they are written large. In the middle,
/// where the builder starts them, they are written as on every other banner.
AlignmentDirectional? _placeOf(ThemeSectionSchema section) =>
    section.type != 'banner_strip'
        ? null
        : switch (section.settings.string('place')) {
            'start' => AlignmentDirectional.bottomStart,
            'end' => AlignmentDirectional.bottomEnd,
            _ => null,
          };

/// One banner: its image, its optional text overlay, and its tap.
class PictureTile extends StatelessWidget {
  const PictureTile({
    super.key,
    required this.section,
    required this.card,
    required this.radius,
    required this.overlayText,
    this.isBare = false,
    this.rotateMs = 4000,
  });

  final ThemeSectionSchema section;
  final ThemeCard card;
  final double radius;
  final bool overlayText;

  /// Whether something else is around it, which carries its shadow, its corners and its tap.
  final bool isBare;

  /// The section's image_rotate_interval_ms — only felt by a card carrying extra frames.
  final int rotateMs;

  /// How dark the merchant wants the photo, in per cent, with where the builder starts it. A
  /// section says it for a strip, and a tile for itself.
  (int, int)? get _askedVeil {
    final (settings, start) = switch (section.type) {
      'banner_strip' => (section.settings, 45),
      'interest_tiles' => (card.settings, 35),
      _ => (card.settings, 30),
    };
    final asked = int.tryParse(settings.string('overlay') ?? '');
    return asked == null ? null : (asked.clamp(0, 90), start);
  }

  /// What a darker veil adds over the whole photo.
  double get _wash => switch (_askedVeil) {
        (final asked, final start) when asked > start => (asked - start) / 100,
        _ => 0,
      };

  /// How soon a photograph goes out above its words: later under a lighter veil, and never at once.
  double get _middle => switch (_askedVeil) {
        (final asked, final start) when asked < start =>
          _soonest + (1 - _soonest) * asked / start,
        _ => 1,
      };
  static const double _soonest = .72;

  /// How much of a tile the words under its picture may take.
  static const double _belowMost = .55;

  /// Under this height a tile has room for its picture and little more than its name.
  static const double _low = 200;

  /// What the badge in the corner takes of the height.
  static const double _badge = 42;

  /// The same tile with its words on the page under the picture.
  Widget _withWordsBelow(BuildContext context) {
    final tile = LayoutBuilder(
      builder: (context, room) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PictureTile(
              section: section,
              card: card,
              radius: radius,
              overlayText: false,
              isBare: true,
              rotateMs: rotateMs,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room.maxHeight * _belowMost),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.topStart
                  .resolve(Directionality.of(context)),
              child: SizedBox(
                width: room.maxWidth,
                child: Padding(
                  // A row that is swiped reaches the edge of the screen.
                  padding: EdgeInsets.symmetric(
                      horizontal:
                          section.settings.string('display') == 'swipe'
                              ? 14
                              : 2),
                  child: _CardText(
                      card: card,
                      isBelow: true,
                      most: room.maxHeight * _belowMost),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return BannerSectionRenderer._tappable(card)
        ? InkWell(
            onTap: () => BannerSectionRenderer._tap(context, card),
            child: tile)
        : tile;
  }

  /// White words stay legible on a photograph the merchant chose without knowing what would stand on
  /// it: it goes out into the night under them, and what it is of is seen above them as it was taken.
  /// Dark words of the merchant's choosing want a pale mist. A drawn stage and a plain colour are
  /// what they are, and carry them as they stand.
  Widget _withWords(ThemeStyle style, Widget picture) {
    final place = _placeOf(section);
    final isPhoto = card.frames.isNotEmpty;
    final isDark = _isWrittenDark(style, card);
    final isDrawn = !isPhoto && style.color(card.background) == null;

    return LayoutBuilder(
      builder: (context, room) {
        final isLow = room.maxHeight < _low;
        final air = place != null
            ? const EdgeInsets.fromLTRB(22, 14, 22, 26)
            : EdgeInsets.all(isLow ? 14 : 18);
        final most = math.min(
            room.maxHeight - (card.badge == null ? 0 : _badge),
            isPhoto
                ? room.maxHeight * (isLow ? .7 : .8)
                : double.infinity);
        final words = ConstrainedBox(
          constraints: BoxConstraints(maxHeight: room.maxHeight),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.bottomStart
                .resolve(Directionality.of(context)),
            child: SizedBox(
              width: room.maxWidth,
              child: Align(
                alignment: place ?? Alignment.center,
                child: Container(
                  width: place == null
                      ? room.maxWidth
                      : math.min(room.maxWidth, 620),
                  padding: air,
                  child: _CardText(
                    card: card,
                    isLarge: place != null,
                    room: room.maxWidth,
                    most: most - air.vertical,
                    isBesideAnObject:
                        isDrawn && !LavkooDrawnStage.isTall(room.biggest),
                  ),
                ),
              ),
            ),
          ),
        );

        return isPhoto
            ? LavkooEmergingPicture(
                ground: isDark ? Colors.white : LavkooEmergingPicture.night,
                fades: LavkooEmergingPicture.onATile * _middle,
                picture: picture,
                words: words,
              )
            : Stack(fit: StackFit.expand, children: [
                picture,
                Align(alignment: Alignment.bottomCenter, child: words),
              ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final standsBelow = overlayText &&
        section.type == 'banner_mosaic' &&
        section.settings.string('words_place') == 'below' &&
        (card.eyebrow ?? card.title ?? card.buttonText) != null;
    if (standsBelow) return _withWordsBelow(context);

    final style = ThemeStyle.of(context);
    final image = card.mobileImage;
    final frames = card.frames;
    final framing = PictureFraming.of(section, card);
    final hasText = card.title != null || card.subtitle != null;
    final picture = Stack(fit: StackFit.expand, children: [
      if (framing.fit == BoxFit.contain && image != null)
        ColoredBox(
            color:
                style.color(card.background) ?? style.look.palette.surfaceAlt),
      if (frames.length > 1)
        // The web crossfades a card's extra frames; the same campaign card cycles here.
        PictureFrames(
          images: frames,
          time: Duration(milliseconds: rotateMs.clamp(1500, 20000)),
          framing: framing,
        )
      else if (image != null)
        framing.turn(
          context,
          CustomImageWidget(
            image: image,
            fit: framing.fit,
            alignment: framing.alignment,
          ),
        )
      else if (style.color(card.background) case final colour?)
        ColoredBox(color: colour)
      else
        BannerStage(
            leadsTo: card.action,
            seed: seedOf('${section.uuid}${card.title}')),
      // Multiplied, so that a dark photograph gets darker and not misty.
      if (overlayText && _wash > 0)
        DecoratedBox(
          decoration: BoxDecoration(
            color: LavkooEmergingPicture.night.withValues(alpha: _wash),
            backgroundBlendMode: BlendMode.multiply,
          ),
        ),
    ]);

    final content = Container(
      // A soft ambient shadow separates the banner from the page the way the storefront's card
      // shadows do — depth instead of a flat rectangle, quiet enough to disappear on busy images.
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: isBare ? null : style.look.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (overlayText && hasText)
              _withWords(style, picture)
            else
              picture,
            if (card.badge case final badge?)
              PositionedDirectional(
                top: 12,
                start: 12,
                end: 12,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                    decoration: BoxDecoration(
                      color: style.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: style.look.palette.onPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final alt = card.imageAlt;
    if (isBare || !BannerSectionRenderer._tappable(card)) {
      return alt == null
          ? content
          : Semantics(image: true, label: alt, child: content);
    }

    final tile = InkWell(
      borderRadius: BorderRadius.circular(radius),
      onTap: () => BannerSectionRenderer._tap(context, card),
      child: content,
    );

    // A banner is usually a picture with its words baked into it, so a screen reader finds a
    // tappable rectangle and nothing to call it. The merchant's own title is that name; where the
    // text is drawn on top it is already readable, and labelling twice would repeat it.
    final label = overlayText && hasText
        ? null
        : alt ?? card.title ?? card.subtitle ?? card.buttonText;

    if (label == null) {
      return alt == null ? tile : Semantics(label: alt, child: tile);
    }

    return Semantics(button: true, label: label, child: tile);
  }
}

/// Whether the merchant wrote the words over a photo in a dark colour.
bool _isWrittenDark(ThemeStyle style, ThemeCard card) =>
    (style.color(card.textColor)?.computeLuminance() ?? 1) < .4;

class _CardText extends StatelessWidget {
  const _CardText({
    required this.card,
    this.isLarge = false,
    this.isBelow = false,
    this.isBesideAnObject = false,
    this.room = 0,
    this.most = double.infinity,
  });

  final ThemeCard card;
  final bool isLarge;

  /// Whether they stand on the page and not on a picture.
  final bool isBelow;

  /// Whether the far side of the picture is taken by what is drawn there.
  final bool isBesideAnObject;

  /// How wide the banner is: a wide one speaks louder.
  final double room;

  /// How high the words may stand.
  final double most;

  static const double _wide = 300;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final written = isBelow ? null : style.color(card.textColor);
    final colour =
        isBelow ? style.textPrimary : written ?? look.night.palette.text;
    final isWide = isLarge || room >= _wide;

    final words = LavkooFittingWords(most: most, lines: [
      if (card.eyebrow case final eyebrow?)
        FittingLine(
          importance: 1,
          child: Text(
            eyebrow,
            textDirection: directionOf(eyebrow),
            textAlign: beginningOf(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isBelow
                  ? look.garden.sandText
                  : written?.withValues(alpha: .85) ??
                      look.night.garden.sandText,
              fontSize: isWide ? 14 : 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      if (card.title case final title?)
        FittingLine(
          importance: 3,
          child: LavkooHeadline(
            title,
            color: colour,
            size: isLarge
                ? 40
                : isWide
                    ? 28
                    : 19,
            least: isWide ? 21 : 15,
            maxLines: isLarge || isBesideAnObject ? 3 : 2,
          ),
        ),
      if (card.subtitle case final subtitle?)
        FittingLine(
          importance: 0,
          above: isLarge ? 10 : 3,
          child: Text(
            subtitle,
            textDirection: directionOf(subtitle),
            textAlign: beginningOf(context),
            maxLines: isLarge ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isBelow
                  ? look.garden.secondInk
                  : written?.withValues(alpha: .9) ??
                      look.night.garden.secondInk,
              fontSize: isLarge ? 16 : 14,
              height: 1.4,
            ),
          ),
        ),
      if (card.buttonText case final said?)
        FittingLine(
          importance: 2,
          above: isBelow
              ? 6
              : isWide
                  ? 14
                  : 9,
          isButton: !isBelow,
          child: isBelow
              ? Text(said,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: style.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline))
              : _Said(said, isWide: isWide),
        ),
    ]);

    return isBesideAnObject
        ? FractionallySizedBox(
            widthFactor: LavkooDrawnStage.wordsBeside,
            alignment: AlignmentDirectional.centerStart,
            child: words)
        : words;
  }
}

/// What the merchant wrote on the button of a banner. The whole banner is pressed, so it is drawn
/// and not a button of its own.
class _Said extends StatelessWidget {
  const _Said(this.said, {required this.isWide});

  final String said;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look.night;

    return Container(
      padding: isWide
          ? const EdgeInsets.symmetric(horizontal: 22, vertical: 11)
          : const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: look.palette.text,
        borderRadius: BorderRadius.circular(look.shape.radiusButton),
      ),
      child: Text(
        said,
        textDirection: directionOf(said),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: look.palette.background,
          fontWeight: FontWeight.w800,
          fontSize: isWide ? 15 : 13,
        ),
      ),
    );
  }
}
