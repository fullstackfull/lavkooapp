import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/banner_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/find_among.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shade_under_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The sections whose content is entirely in the payload: trust badges, statistics, testimonials,
/// FAQs, interest tiles, price bands, the app-download strip.
///
/// They share a renderer because they share a structure — a list of blocks, each with a little
/// text and maybe an icon or an image — and differ only in how that list is arranged. The
/// arrangement is chosen from the section type, and everything else is the same code, which is why
/// none of these needed a network call or a model of its own.
class ContentSectionRenderer extends SectionRenderer {
  const ContentSectionRenderer();

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  List<String> get types => const [
    'usp_strip',
    'stats_bar',
    'testimonials',
    'faq',
    'interest_tiles',
    'price_tiles',
    'app_download',
  ];

  /// Almost every one of these draws from its blocks — no blocks means the merchant has not
  /// filled the section in yet, and the page skips it. app_download is the exception: it has NO
  /// block type at all (the store links come from the shop's own config), so demanding blocks
  /// meant the section could never render on any phone.
  @override
  bool canRender(ThemeSectionSchema section) =>
      section.type == 'app_download' || section.blocks.isNotEmpty;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    // «ثقتكم بالأرقام»: نفس شكل الموقع (لوحة بنفسجية داكنة + أيقونة + رقم + وصف)
    if (section.type == 'stats_bar') {
      return ThemeSectionShell(
          section: section,
          hasParts: true,
          isCentred: true,
          child: _StatsPanel(section: section));
    }
    if (section.type == 'app_download') {
      return ThemeSectionShell(
        section: section,
        usualTitle: getTranslated('get_the_app', context),
        child: _AppDownload(section: section),
      );
    }

    final Widget body = switch (contentLayoutFor(section.type, section.variant)) {
      ContentLayout.faqPanel =>
          _asked(section, (found) => _FaqList(section: found)),
      ContentLayout.faqColumns =>
          _asked(section, (found) => _FaqList(section: found, columns: true)),
      ContentLayout.faqCards =>
          _asked(section, (found) => _FaqCards(section: found)),
      ContentLayout.quoteCards =>
          _TestimonialWall(section: section, isInRows: true),
      ContentLayout.quoteCompact =>
          _TestimonialRail(section: section),
      ContentLayout.quoteWall => _TestimonialWall(section: section),
      ContentLayout.circleRow => _BubbleRow(section: section),
      ContentLayout.tileRail => _InterestTiles(section: section, isRail: true),
      ContentLayout.tileGrid => _InterestTiles(section: section),
      ContentLayout.priceGrid => _PriceTiles(section: section),
      ContentLayout.iconPlain =>
          _IconRow(section: section, showLabels: true, dress: _Dress.plain),
      ContentLayout.iconDark =>
          _IconRow(section: section, showLabels: true, dress: _Dress.dark),
      ContentLayout.iconBoxed =>
          _IconRow(section: section, showLabels: true, dress: _Dress.boxed),
    };

    return ThemeSectionShell(
      section: section,
      hasParts: true,
      // The questions are introduced by a panel of their own.
      hasHeading: section.type != 'faq',
      usualEyebrow: section.type == 'testimonials'
          ? getTranslated('customer_voices', context)
          : null,
      isCentred: section.type == 'testimonials',
      child: body,
    );
  }

  static Widget _asked(ThemeSectionSchema section,
          Widget Function(ThemeSectionSchema found) questions) =>
      _FaqIntro(
          section: section,
          child: _FaqFinder(section: section, builder: questions));

  static void _tap(BuildContext context, ThemeSettings settings) =>
      _actions.go(context, _actionOf(settings));

  static bool _tappable(ThemeSettings settings) =>
      _actions.isNavigable(_actionOf(settings));

  /// Where [settings] lead. A band of prices has no link of its own: it leads to the shop's
  /// products between its two ends, which the app has no page of its own for.
  static ThemeAction _actionOf(ThemeSettings settings) {
    final band = settings.priceBand;
    if (!settings.action.isNone || band == null) return settings.action;

    return ThemeAction(
      type: 'url',
      url: '${AppConstants.baseUrl}/products'
          '?min_price=${_plain(band.from)}'
          '${band.to > 0 ? '&max_price=${_plain(band.to)}' : ''}',
    );
  }

  static String _plain(double price) =>
      price == price.roundToDouble() ? '${price.round()}' : '$price';

  /// What a thing is called: the words its merchant gave it, or the two ends of a band of prices.
  static String? _nameOf(BuildContext context, ThemeSettings settings) {
    final given = settings.string('title') ?? settings.string('label');
    final band = settings.priceBand;
    if (given != null || band == null) return given;

    final least =
        PriceConverter.convertPrice(context, band.from);
    final most = band.to;
    return most > 0
        ? '$least - ${PriceConverter.convertPrice(context, most)}'
        : '$least+';
  }

  /// The small drawings the builder offers for a badge or a number.
  static IconData? _iconNamed(String? name) =>
      switch ((name ?? '').trim().toLowerCase()) {
        'support' || 'headset' || 'headphones' => Icons.headphones_outlined,
        'secure' || 'lock' || 'shield' => Icons.lock_outline_rounded,
        'shipping' || 'truck' || 'delivery' => Icons.local_shipping_outlined,
        'authentic' => Icons.verified_user_outlined,
        'returns' => Icons.replay_rounded,
        'gift' => Icons.card_giftcard_rounded,
        'star' => Icons.star_outline_rounded,
        'heart' => Icons.favorite_border_rounded,
        _ => null,
      };
}

/// Every look this renderer can draw.
///
/// One enum rather than a switch per widget so the mapping below can be read — and tested —
/// against the display styles the builder actually offers. The bug that motivated it: the tile
/// section branched on a style called `bubbles` that the builder never produces, so a merchant
/// choosing "circles" got the grid, silently, forever.
enum ContentLayout {
  iconBoxed,
  iconPlain,
  iconDark,
  tileGrid,
  circleRow,
  tileRail,
  priceGrid,
  quoteCards,
  quoteWall,
  quoteCompact,
  faqPanel,
  faqColumns,
  faqCards,
}

/// The layout a section type and display style ask for.
///
/// Every branch here matches a value in `SectionRegistry`'s options for that type. A style this
/// build has never heard of falls to the type's default rather than to nothing, so a section
/// composed on a newer server still draws.
ContentLayout contentLayoutFor(String type, String? variant) {
  return switch (type) {
    'faq' => switch (variant) {
      'two_column' => ContentLayout.faqColumns,
      'cards' => ContentLayout.faqCards,
      _ => ContentLayout.faqPanel,
    },
    'testimonials' => switch (variant) {
      'wall' => ContentLayout.quoteWall,
      'compact' => ContentLayout.quoteCompact,
      _ => ContentLayout.quoteCards,
    },
    'interest_tiles' => switch (variant) {
      'circles' => ContentLayout.circleRow,
      'rail' => ContentLayout.tileRail,
      _ => ContentLayout.tileGrid,
    },
    'price_tiles' => ContentLayout.priceGrid,
  // usp_strip, stats_bar and the app-download strip are one row in three dresses.
    _ => switch (variant) {
      'plain' => ContentLayout.iconPlain,
      'dark' => ContentLayout.iconDark,
      _ => ContentLayout.iconBoxed,
    },
  };
}

/// A row of small items — a trust badge, a statistic, a store link. Scrollable rather than
/// squeezed, because four of these across a phone leaves each one unreadable.
/// How an icon row dresses: a bordered card, bare text, or an inverted dark band — the
/// boxed / plain / dark options the builder offers on trust strips and stat bars.
enum _Dress { boxed, plain, dark }

class _IconRow extends StatelessWidget {
  const _IconRow({
    required this.section,
    required this.showLabels,
    this.dress = _Dress.boxed,
  });

  final ThemeSectionSchema section;
  final bool showLabels;
  final _Dress dress;

  static const double _gap = 16;

  @override
  Widget build(BuildContext context) {
    final side = SectionEdge.of(context);
    final columns = section.settings.forScreen(context, 'columns') ??
        (MediaQuery.sizeOf(context).width < 600
            ? 2
            : math.min(section.settings.integer('columns', 4),
                math.max(1, section.blocks.length)));

    // Two beside each other on a phone, under large letters each on a row of its own.
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: SectionColumns(
        columns: columns == 2 && MediaQuery.textScalerOf(context).scale(1) > 1.4
            ? 1
            : columns.clamp(1, 6),
        gap: _gap,
        isLevel: true,
        children: [
          for (final block in section.blocks) _badge(context, block.settings),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context, ThemeSettings settings) {
    final style = ThemeStyle.of(context);
    final theme = Theme.of(context);
    final corners = BorderRadius.circular(style.radius);

    final Color tileColor = switch (dress) {
      _Dress.dark => style.look.experience.dark.surface,
      _Dress.plain => Colors.transparent,
      _Dress.boxed => style.surface,
    };
    final Color titleColor = dress == _Dress.dark
        ? style.look.experience.dark.text
        : (theme.textTheme.bodyMedium?.color ?? style.textPrimary);
    final Color subtitleColor = dress == _Dress.dark
        ? style.look.experience.dark.mutedText
        : style.mutedText;
    final title = settings.string('title') ?? settings.string('value');
    final subtitle = settings.string('subtitle') ?? settings.string('label');
    final image = settings.string('image');
    final icon =
        ContentSectionRenderer._iconNamed(settings.string('icon'));

    final isDark = dress == _Dress.dark;
    final sign = image != null
        ? ClipOval(
            child: CustomImageWidget(image: image, height: 26, width: 26))
        : icon == null
            ? null
            : Icon(icon,
                size: 22,
                color: isDark
                    ? style.look.experience.dark.accent
                    : style.primary);

    final words = Padding(
      padding: dress == _Dress.plain
          ? EdgeInsets.zero
          : const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sign != null) ...[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? style.look.experience.dark.background
                    : style.primary.withValues(alpha: .09),
              ),
              child: sign,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title,
                    textDirection: directionOf(title),
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 15.5,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: titleColor),
                  ),
                if (showLabels && subtitle != null)
                  Text(
                    subtitle,
                    textDirection: directionOf(subtitle),
                    style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13.5, height: 1.5, color: subtitleColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    final isGlass = dress == _Dress.boxed &&
        section.settings.string('section_glass') == 'glass';
    final tile = isGlass
        ? LavkooGlass(
            look: style.look,
            place: GlassPlace.hero,
            corners: corners,
            child: words)
        : DecoratedBox(
            decoration: BoxDecoration(
              color: tileColor,
              borderRadius: corners,
              border: dress == _Dress.boxed
                  ? Border.all(color: style.border)
                  : null,
            ),
            child: words,
          );

    if (!ContentSectionRenderer._tappable(settings)) return tile;

    return InkWell(
      borderRadius: corners,
      onTap: () => ContentSectionRenderer._tap(context, settings),
      child: tile,
    );
  }
}

/// Interest tiles: a picture with its words on its foot, two across on a phone.
class _InterestTiles extends StatelessWidget {
  const _InterestTiles({required this.section, this.isRail = false});

  final ThemeSectionSchema section;

  /// The builder's "rail" style: the same tiles, scrolled sideways instead of wrapped.
  final bool isRail;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final side = SectionEdge.of(context);
    final page = MediaQuery.sizeOf(context).width;
    final asked = settings.forScreen(context, 'columns')?.clamp(1, 6);
    final gap = settings.integer('gap', 16).clamp(0, 64).toDouble();
    final height =
        (settings.forScreen(context, 'height') ?? settings.integer('height', 260))
            .clamp(80, 900)
            .toDouble();

    if (isRail) {
      return SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: side),
          itemCount: section.blocks.length,
          separatorBuilder: (_, __) => SizedBox(width: gap),
          itemBuilder: (context, index) => SectionPart(
            index: index,
            child: SizedBox(
              // The edge of the next is in sight, which is what says that the row moves.
              width: asked == null
                  ? (page * .6).clamp(180, 320)
                  : page / (asked + .35),
              child: _tile(context, section.blocks[index].settings),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: SectionColumns(
        columns: asked ?? _columnsOf(context, settings, 3),
        gap: gap,
        children: [
          for (final block in section.blocks)
            SizedBox(height: height, child: _tile(context, block.settings)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, ThemeSettings settings) => PictureTile(
        section: section,
        card: ThemeCard(
            settings: settings,
            action: ContentSectionRenderer._actionOf(settings)),
        radius: ThemeStyle.of(context).bannerRadius,
        overlayText: true,
      );
}

/// How many of a section's things stand beside each other where its merchant said it for the wide
/// page only: two on a phone, and there as many as they said.
int _columnsOf(BuildContext context, ThemeSettings settings, int usual) =>
    MediaQuery.sizeOf(context).width < 768
        ? 2
        : settings.integer('columns', usual).clamp(1, 6);

/// What a customer can spend, a tile in the colour of the brand for each band of it.
class _PriceTiles extends StatelessWidget {
  const _PriceTiles({required this.section});

  final ThemeSectionSchema section;

  static const double _least = 118;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: SectionColumns(
          columns: section.settings.forScreen(context, 'columns')?.clamp(1, 6) ??
              _columnsOf(context, section.settings, 4),
          gap: 16,
          isLevel: true,
          children: [
            for (final block in section.blocks) _tile(context, block.settings),
          ],
        ),
      );

  Widget _tile(BuildContext context, ThemeSettings settings) {
    final style = ThemeStyle.of(context);
    final corners = BorderRadius.circular(style.bannerRadius);
    final hasPicture = settings.string('image') != null;
    final name = ContentSectionRenderer._nameOf(context, settings);

    final tile = ClipRRect(
      borderRadius: corners,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: hasPicture
                ? ThemePicture(settings: settings)
                : DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: style.look.glow(style.primary))),
          ),
          if (hasPicture)
            Positioned.fill(
              child: ColoredBox(
                  color: ShadeUnderWords.night.withValues(alpha: .66)),
            ),
          Container(
            constraints: const BoxConstraints(minHeight: _least),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(12),
            child: Text(
              name ?? '',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color:
                        hasPicture ? Colors.white : style.look.palette.onPrimary,
                    fontSize: 17,
                    height: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      ),
    );

    if (!ContentSectionRenderer._tappable(settings)) return tile;

    return InkWell(
      borderRadius: corners,
      onTap: () => ContentSectionRenderer._tap(context, settings),
      child: tile,
    );
  }
}

/// Interest tiles as round bubbles — the builder's "bubbles" style, the same circular grammar
/// shoppers already know from the category rail.
class _BubbleRow extends StatelessWidget {
  const _BubbleRow({required this.section});

  static const double _size = 74;

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final blocks = section.blocks;
    final rows = section.settings.string('arrangement') == 'two_rows' ? 2 : 1;
    final columns = (blocks.length / rows).ceil();

    return SizedBox(
      height: rowHeight(context, fixed: _size + 8, letters: 36) * rows,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: columns,
        separatorBuilder: (_, __) =>
            const SizedBox(width: Dimensions.paddingSizeSmall),
        // One above the other, so that both rows are swiped as one.
        itemBuilder: (context, column) => Column(
          children: [
            for (var index = column * rows;
                index < (column + 1) * rows;
                index++)
              Expanded(
                child: index < blocks.length
                    ? _bubble(context, index, blocks[index].settings)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context, int index, ThemeSettings settings) {
    final title = settings.string('title') ?? settings.string('label');

    final bubble = SizedBox(
      width: _size + 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: SizedBox(
              height: _size,
              width: _size,
              child: settings.string('image') != null
                  ? ThemePicture(settings: settings)
                  : ColoredBox(color: ThemeStyle.of(context).surface),
            ),
          ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );

    return SectionPart(
      index: index,
      child: !ContentSectionRenderer._tappable(settings)
          ? bubble
          : InkWell(
              customBorder: const CircleBorder(),
              onTap: () => ContentSectionRenderer._tap(context, settings),
              child: bubble,
            ),
    );
  }
}

/// Customer quotes, one card at a time.
class _TestimonialRail extends StatelessWidget {
  const _TestimonialRail({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final page = MediaQuery.sizeOf(context).width;
    final columns = section.settings.forScreen(context, 'columns');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, block) in section.blocks.indexed) ...[
              if (index > 0) const SizedBox(width: Dimensions.paddingSizeSmall),
              SectionPart(
                index: index,
                child: SizedBox(
                  // As many beside each other as were asked for on a phone, the next in sight.
                  width: columns == null
                      ? page * 0.55
                      : page / (columns.clamp(1, 3) + .2),
                  child: _Quote(settings: block.settings, lines: 2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One customer's words: the stars they gave, what they said, who they are and what they bought.
class _Quote extends StatelessWidget {
  const _Quote({required this.settings, this.lines});

  final ThemeSettings settings;

  /// How many lines of it are shown, or all of them.
  final int? lines;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final said = settings.string('body');
    final quote = said ?? settings.string('subtitle');
    final author = settings.string('title') ?? settings.string('name');
    final product = said == null ? null : settings.string('subtitle');
    final stars = settings.decimal('rating', 0).round().clamp(0, 5);

    // A short one stands beside others and keeps to its words.
    final isShort = lines != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isShort ? 15 : 20),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(style.radius),
        border: Border.all(color: style.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isShort)
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(bottom: 11),
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: style.look.palette.surfaceAlt),
              child: Icon(Icons.format_quote_rounded,
                  size: 20, color: style.primary),
            ),
          if (stars > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                label: '$stars / 5',
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var star = 1; star <= 5; star++)
                    Icon(
                        star <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: BrandColors.star),
                ]),
              ),
            ),
          if (quote != null)
            Text(
              quote,
              textDirection: directionOf(quote),
              maxLines: lines,
              overflow: isShort ? TextOverflow.ellipsis : null,
              style: small?.copyWith(fontSize: 14, height: 1.6),
            ),
          if (author != null || product != null)
            Padding(
              padding: EdgeInsets.only(top: isShort ? 6 : 14),
              child: Row(children: [
                if (author != null && !isShort) ...[
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: style.primary,
                    child: ExcludeSemantics(
                      child: Text(author.characters.first,
                          textScaler: TextScaler.noScaling,
                          style: small?.copyWith(
                              color: style.look.palette.onPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (author != null)
                        Text(
                          author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: small?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: style.textPrimary),
                        ),
                      if (product != null)
                        Text(
                          product,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: small?.copyWith(
                              fontSize: 12, color: style.mutedText),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

/// Questions and answers, collapsed until asked for.
class _FaqList extends StatelessWidget {
  const _FaqList({required this.section, this.columns = false});

  final ThemeSectionSchema section;

  /// The builder's "two column" style. Honoured where there is width for it and ignored on a
  /// phone, because two columns of collapsible questions across 390 logical pixels is one column
  /// of unreadable ones — the option means "use the room if you have it", not "halve the text".
  final bool columns;

  @override
  Widget build(BuildContext context) {
    if (columns && MediaQuery.sizeOf(context).width >= 600) {
      final half = (section.blocks.length / 2).ceil();

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _column(context, section.blocks.take(half))),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            Expanded(child: _column(context, section.blocks.skip(half))),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: _column(context, section.blocks),
    );
  }

  Widget _column(BuildContext context, Iterable<ThemeBlock> blocks) {
    final style = ThemeStyle.of(context);
    final asked = [
      for (final block in blocks)
        if (_questionOf(block.settings) case final question?)
          (block, question, _answerOf(block.settings)),
    ];

    return Column(
      children: [
        for (final (index, (block, question, answer)) in asked.indexed)
          SectionPart(
            key: ObjectKey(block),
            index: index,
            child: Theme(
              // ExpansionTile draws its own dividers over the card border, which reads as a
              // double line on every row. Removing them here rather than restyling every row.
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              // A press is drawn on this, over whatever ground the section stands on.
              child: Material(
                type: MaterialType.transparency,
                shape: Border(bottom: BorderSide(color: style.border)),
                child: ExpansionTile(
                  // The first answer shows what the rows hold, beside a panel as on the website.
                  initiallyExpanded: !columns && index == 0,
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  title: Text(
                    question,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  children: [
                    if (answer != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          answer,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: style.mutedText,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The questions a customer is looking for: those of one subject, those with some words, or both.
class _FaqFinder extends StatefulWidget {
  const _FaqFinder({required this.section, required this.builder});

  final ThemeSectionSchema section;
  final Widget Function(ThemeSectionSchema found) builder;

  static String _subjectOf(ThemeBlock block) =>
      block.settings.string('subject') ?? '';

  @override
  State<_FaqFinder> createState() => _FaqFinderState();
}

class _FaqFinderState extends State<_FaqFinder> {
  String _subject = '';
  String _wanted = '';

  bool _isFound(ThemeBlock block) =>
      (_subject.isEmpty || _FaqFinder._subjectOf(block) == _subject) &&
      plainWords('${_questionOf(block.settings)} ${_answerOf(block.settings) ?? ''}')
          .contains(plainWords(_wanted));

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final asked = [
      for (final block in section.blocks)
        if (_questionOf(block.settings) != null) block,
    ];
    final subjects = {for (final block in asked) _FaqFinder._subjectOf(block)};
    final hasSubjects = subjects.length > 1;
    final hasField = section.settings.flag('with_search', false);
    if (!hasSubjects && !hasField) return widget.builder(section);

    final edge = SectionEdge.of(context);
    final found = asked.where(_isFound).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (hasField)
        Padding(
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 14),
          child: FindField(
            label: 'search_in_the_questions',
            hint: 'search_in_the_questions',
            onWanted: (words) => setState(() => _wanted = words),
          ),
        ),
      if (hasSubjects)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 10),
          child: Row(children: [
            for (final subject in {'', ...subjects})
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoicePill(
                  name: subject.isEmpty
                      ? getTranslated('all', context) ?? ''
                      : subject,
                  isChosen: subject == _subject,
                  onTap: () => setState(() => _subject = subject),
                ),
              ),
          ]),
        ),
      if (found.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: edge, vertical: 18),
          child: Semantics(
            liveRegion: true,
            child: Text(getTranslated('no_question_was_found', context) ?? '',
                style: TextStyle(color: ThemeStyle.of(context).mutedText)),
          ),
        )
      else
        widget.builder(section.withBlocks(found)),
    ]);
  }
}

String? _questionOf(ThemeSettings settings) =>
    settings.string('question') ?? settings.string('title');

String? _answerOf(ThemeSettings settings) =>
    settings.string('answer') ?? settings.string('body');

/// What stands over the questions: whose they are, and the way on from them, which is the link the
/// merchant gave or the shop's contacts where they only wrote what the button says.
class _FaqIntro extends StatelessWidget {
  const _FaqIntro({required this.section, required this.child});

  final ThemeSectionSchema section;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final style = ThemeStyle.of(context);
    final night = style.look.experience.dark;
    final words = Theme.of(context).textTheme;
    final side = SectionSide.of(settings);
    final hasLink = ContentSectionRenderer._tappable(settings);
    final label = settings.string('button_text');
    final eyebrow = section.eyebrow ?? getTranslated('help_center', context);
    final title =
        section.title ?? getTranslated('frequently_asked_questions', context);
    final subtitle = section.subtitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
          child: SectionPart(
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: style.look.glow(night.surface),
                borderRadius: BorderRadius.circular(style.bannerRadius),
              ),
              child: Column(
                crossAxisAlignment: side.cross,
                children: [
                  if (eyebrow != null)
                    Text(eyebrow,
                        textAlign: side.text,
                        style: words.bodySmall?.copyWith(
                            color: night.mutedText,
                            fontSize: 14,
                            fontWeight: FontWeight.w500)),
                  if (title != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(title,
                          textAlign: side.text,
                          style: words.titleMedium?.copyWith(
                              color: night.text,
                              fontSize: 20,
                              height: 1.4,
                              fontWeight:
                                  style.look.typography.headingWeight)),
                    ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(subtitle,
                          textAlign: side.text,
                          style: words.bodySmall?.copyWith(
                              color: night.mutedText,
                              fontSize: 14,
                              height: 1.6)),
                    ),
                  if (label != null || hasLink)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: LavkooButton(
                        look: style.look,
                        label: label ?? getTranslated('read_more', context) ?? '',
                        color: night.text,
                        textColor: night.background,
                        air: 24,
                        onTap: () => hasLink
                            ? ContentSectionRenderer._tap(context, settings)
                            : RouterHelper.getContactUsScreenRoute(
                                action: RouteAction.push),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        child,
      ],
    );
  }
}

/// Questions and answers as open cards — the builder's "cards" style.
///
/// The difference from the panel list is not decoration: an expander hides every answer behind a
/// tap, which is right for twenty shipping questions and wrong for the three a shop wants read.
class _FaqCards extends StatelessWidget {
  const _FaqCards({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(
        children: [
          for (final (index, block) in section.blocks.indexed)
            if (_questionOf(block.settings) != null)
              SectionPart(index: index, child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                decoration: BoxDecoration(
                  color: style.surface,
                  borderRadius: BorderRadius.circular(style.radius),
                  border: Border.all(color: style.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _questionOf(block.settings)!,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (_answerOf(block.settings) != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _answerOf(block.settings)!,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: style.mutedText),
                        ),
                      ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

/// Quotes stacked down the page rather than scrolled sideways — the builder's "wall" style.
///
/// A rail shows one quote at a time and asks to be swiped; a wall is read. Which is right depends
/// on whether the reviews are the point of the section or the seasoning on it, and that is the
/// merchant's call, not the renderer's.
class _TestimonialWall extends StatelessWidget {
  const _TestimonialWall({required this.section, this.isInRows = false});

  final ThemeSectionSchema section;

  /// Whether those beside each other are cards of one height, and not a wall of any height.
  final bool isInRows;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: SectionColumns(
          columns:
              section.settings.forScreen(context, 'columns')?.clamp(1, 3) ??
                  (isInRows && MediaQuery.sizeOf(context).width >= 768
                      ? section.settings.integer('columns', 3).clamp(1, 3)
                      : 1),
          gap: 13,
          isLevel: isInRows,
          children: [
            for (final block in section.blocks) _Quote(settings: block.settings),
          ],
        ),
      );
}

/// «ثقتكم بالأرقام» بنفس شكل الموقع: بطاقتان في الصف على الهاتف
class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.section});

  final ThemeSectionSchema section;

  /// حجم البطاقة الواحدة بالصف الأفقي.
  static const double _tileHeight = 148;

  /// أسماء الحقول المحتملة من السيرفر (أول واحد موجود يُستعمل).
  static const _valueKeys = ['value', 'number', 'count', 'stat', 'counter', 'total', 'amount'];
  static const _labelKeys = ['label', 'subtitle', 'title', 'name', 'text', 'description'];

  static String? _first(ThemeSettings s, List<String> keys) {
    for (final key in keys) {
      final v = s.string(key);
      if (v != null) return v;
    }
    return null;
  }

  static IconData _iconFor(String? iconName, String? label, int index) {
    // أسماء الأيقونات القادمة من الداشبورد (نفس أيقونات الموقع: سماعة، قفل، شاحنة)
    final byName = ContentSectionRenderer._iconNamed(iconName);
    if (byName != null) return byName;

    final hint = '${iconName ?? ''} ${label ?? ''}'.toLowerCase();
    bool has(List<String> words) => words.any(hint.contains);

    if (has(['headset', 'headphone', 'support', 'customer', 'user', 'people', 'عملاء', 'عميل'])) {
      return Icons.headset_mic_rounded;
    }
    if (has(['truck', 'ship', 'deliver', 'order', 'طلب', 'توصيل'])) {
      return Icons.local_shipping_rounded;
    }
    if (has(['brand', 'award', 'medal', 'علامات', 'ماركة'])) {
      return Icons.workspace_premium_rounded;
    }
    if (has(['bag', 'product', 'box', 'package', 'shop', 'store', 'منتج'])) {
      return Icons.shopping_bag_rounded;
    }
    if (has(['star', 'rating', 'review'])) return Icons.star_rounded;
    if (has(['heart', 'like'])) return Icons.favorite_rounded;
    if (has(['shield', 'secure', 'lock', 'safe'])) return Icons.verified_user_rounded;

    const fallback = [
      Icons.headset_mic_rounded,
      Icons.shopping_bag_rounded,
      Icons.workspace_premium_rounded,
      Icons.local_shipping_rounded,
    ];
    return fallback[index % fallback.length];
  }

  @override
  Widget build(BuildContext context) {
    final blocks = section.blocks;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionColumns(
        columns: section.settings.forScreen(context, 'columns')?.clamp(1, 4) ??
            _columnsOf(context, section.settings, 4),
        gap: 16,
        children: [
          for (final (index, block) in blocks.indexed)
            SizedBox(
              height: _tileHeight,
              child: _StatTile(
                settings: block.settings,
                index: index,
                isDark: section.variant == 'dark',
                counts: section.settings.flag('animate', true),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.settings,
    required this.index,
    required this.isDark,
    required this.counts,
  });

  final ThemeSettings settings;
  final int index;

  /// The builder's "dark" style: the shop's own night, whatever the page stands in.
  final bool isDark;

  /// Whether the number counts up to itself as it comes in sight.
  final bool counts;

  @override
  Widget build(BuildContext context) {
    var value = _StatsPanel._first(settings, _StatsPanel._valueKeys);
    final label = _StatsPanel._first(
      settings,
      _StatsPanel._labelKeys.where((k) => settings.string(k) != value).toList(),
    );
    final style = ThemeStyle.of(context);
    final palette =
        isDark ? style.look.experience.dark : style.look.palette;
    final whole = int.tryParse(value ?? '');
    final prefix = settings.string('prefix') ?? '';
    final suffix = settings.string('suffix') ?? '';
    // A number as the shop writes them, between the words its merchant put around it.
    String written(int number) =>
        '$prefix${NumberFormat.decimalPattern('en').format(number)}$suffix';
    if (whole != null) {
      value = written(whole);
    } else if (value != null) {
      if (prefix.isNotEmpty && !value.startsWith(prefix)) value = '$prefix$value';
      if (suffix.isNotEmpty && !value.endsWith(suffix)) value = '$value$suffix';
    }
    final motion = LavkooMotion.of(context);

    final image = settings.string('image');
    final icon = _StatsPanel._iconFor(settings.string('icon'), label, index);

    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      // The grid gives a tile a fixed height, so a long label or a large text scale made the column taller than its cell (the render matrix
      // reports an overflow of 17 pixels): the content is scaled down to fit, wrapping at the width of the tile as before, and is unchanged
      // when it already fits.
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isDark ? palette.primary : palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: image != null
                      ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CustomImageWidget(image: image, fit: BoxFit.contain),
                  )
                      : Icon(icon,
                          color: isDark ? palette.onPrimary : palette.primary,
                          size: 26),
                ),
                if (value != null) ...[
                  const SizedBox(height: 12),
                  _Counted(
                    to: counts && motion.allowsAutoplay ? whole : null,
                    written: written,
                    whole: value,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ],
                if (label != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.mutedText,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A number that counts up to itself once, or stands as it is written.
class _Counted extends StatelessWidget {
  const _Counted({
    required this.to,
    required this.written,
    required this.whole,
    required this.style,
  });

  final int? to;
  final String Function(int number) written;
  final String whole;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    Widget number(String words) => Text(
          words,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: whole,
          style: style,
        );
    if (to == null) return number(whole);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: to!.toDouble()),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, reached, _) => number(written(reached.round())),
    );
  }
}

/// The way to the shop's page in the phone's own store, with the picture and the words its
/// merchant put beside it. The app is already here: what is left to do there is to rate it, to
/// update it and to send it to somebody.
class _AppDownload extends StatelessWidget {
  const _AppDownload({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final stores = context
        .read<SplashController?>()
        ?.configModel
        ?.userAppVersionControl;
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    final link = (isApple ? stores?.forIos : stores?.forAndroid)?.link;
    final hasPicture = settings.string('image') != null;
    final isStrip = section.variant == 'strip';

    final button = link == null || link.trim().isEmpty
        ? null
        : LavkooButton(
            look: style.look,
            label: isApple ? 'App Store' : 'Google Play',
            onTap: () =>
                _actions.go(context, ThemeAction(type: 'url', url: link)),
          );
    final picture = !hasPicture
        ? null
        : ClipRRect(
            borderRadius: BorderRadius.circular(style.radius),
            child: SizedBox(
              height: isStrip ? 72 : 200,
              width: isStrip ? 72 : double.infinity,
              child: ThemePicture(settings: settings),
            ),
          );

    final score = settings.string('store_score');
    final downloads = settings.string('downloads');
    final told = score == null && downloads == null
        ? null
        : Wrap(
            alignment:
                isStrip ? WrapAlignment.start : WrapAlignment.spaceEvenly,
            spacing: 28,
            runSpacing: 8,
            children: [
              if (score != null)
                _Told(figure: score, meaning: 'app_rating', isScore: true),
              if (downloads != null)
                _Told(figure: downloads, meaning: 'downloads'),
            ],
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: isStrip
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (told != null) ...[told, const SizedBox(height: 12)],
                Row(children: [
                  if (picture != null) ...[picture, const SizedBox(width: 12)],
                  if (button != null) Expanded(child: button),
                ]),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (picture != null) picture,
                if (told != null)
                  Padding(
                      padding: EdgeInsets.only(top: picture == null ? 0 : 14),
                      child: told),
                if ((picture != null || told != null) && button != null)
                  const SizedBox(height: 12),
                if (button != null) button,
              ],
            ),
    );
  }
}

/// A figure the merchant took from the phone's store, and what it counts.
class _Told extends StatelessWidget {
  const _Told(
      {required this.figure, required this.meaning, this.isScore = false});

  final String figure;
  final String meaning;
  final bool isScore;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return MergeSemantics(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          if (isScore) ...[
            Icon(Icons.star_rounded, size: 20, color: style.accent),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(figure,
                textDirection: directionOf(figure),
                style: TextStyle(
                    color: style.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
        Text(getTranslated(meaning, context) ?? '',
            style: TextStyle(color: style.mutedText, fontSize: 13.5)),
      ]),
    );
  }
}
