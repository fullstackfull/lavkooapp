import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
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
          section: section, hasParts: true, child: _StatsPanel(section: section));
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
          _FaqMore(section: section, child: _FaqList(section: section)),
      ContentLayout.faqColumns => _FaqMore(
          section: section, child: _FaqList(section: section, columns: true)),
      ContentLayout.faqCards =>
          _FaqMore(section: section, child: _FaqCards(section: section)),
      ContentLayout.quoteCards => _TestimonialRail(section: section),
      ContentLayout.quoteCompact =>
          _TestimonialRail(section: section, compact: true),
      ContentLayout.quoteWall => _TestimonialWall(section: section),
      ContentLayout.circleRow => _BubbleRow(section: section),
      ContentLayout.tileRail => _TileGrid(section: section, rail: true),
      ContentLayout.tileGrid => _TileGrid(section: section),
      ContentLayout.iconPlain =>
          _IconRow(section: section, showLabels: true, dress: _Dress.plain),
      ContentLayout.iconDark =>
          _IconRow(section: section, showLabels: true, dress: _Dress.dark),
      ContentLayout.iconBoxed =>
          _IconRow(section: section, showLabels: true, dress: _Dress.boxed),
    };

    return ThemeSectionShell(section: section, hasParts: true, child: body);
  }

  static void _tap(BuildContext context, ThemeSettings settings) =>
      _actions.go(context, _actionOf(settings));

  static bool _tappable(ThemeSettings settings) =>
      _actions.isNavigable(_actionOf(settings));

  /// Where [settings] lead. A band of prices has no link of its own: it leads to the shop's
  /// products between its two ends, which the app has no page of its own for.
  static ThemeAction _actionOf(ThemeSettings settings) {
    if (!settings.action.isNone || !_isBand(settings)) return settings.action;

    final most = settings.decimal('max', 0);
    return ThemeAction(
      type: 'url',
      url: '${AppConstants.baseUrl}/products'
          '?min_price=${_plain(settings.decimal('min', 0))}'
          '${most > 0 ? '&max_price=${_plain(most)}' : ''}',
    );
  }

  static bool _isBand(ThemeSettings settings) =>
      settings.string('min') != null || settings.string('max') != null;

  static String _plain(double price) =>
      price == price.roundToDouble() ? '${price.round()}' : '$price';

  /// What a thing is called: the words its merchant gave it, or the two ends of a band of prices.
  static String? _nameOf(BuildContext context, ThemeSettings settings) {
    final given = settings.string('title') ?? settings.string('label');
    if (given != null || !_isBand(settings)) return given;

    final least =
        PriceConverter.convertPrice(context, settings.decimal('min', 0));
    final most = settings.decimal('max', 0);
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
    'price_tiles' => ContentLayout.tileGrid,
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

  static const double _gap = Dimensions.paddingSizeSmall;

  @override
  Widget build(BuildContext context) {
    final side = SectionEdge.of(context);
    final columns = section.settings.forScreen(context, 'columns');

    // Swiped along, as many across a phone leave each unreadable; a merchant who wrote a number
    // of columns for phones has it.
    if (columns != null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: SectionColumns(
          columns: columns.clamp(1, 6),
          gap: _gap,
          isLevel: true,
          children: [
            for (final block in section.blocks) _badge(context, block.settings),
          ],
        ),
      );
    }

    return SizedBox(
      height: rowHeight(context, fixed: 28, letters: 64),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        itemCount: section.blocks.length,
        separatorBuilder: (_, __) => const SizedBox(width: _gap),
        itemBuilder: (context, index) => SectionPart(
          index: index,
          child: SizedBox(
              width: 172, child: _badge(context, section.blocks[index].settings)),
        ),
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

    final words = Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      child: Row(
        children: [
          if (image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CustomImageWidget(image: image, height: 34, width: 34),
            )
          else if (icon != null)
            Icon(icon,
                size: 26,
                color: dress == _Dress.dark
                    ? style.look.experience.dark.accent
                    : style.primary),
          if (image != null || icon != null) const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700, color: titleColor),
                  ),
                if (showLabels && subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: subtitleColor),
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

/// Interest and price tiles: a picture with a label, two or three across.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.section, this.rail = false});

  final ThemeSectionSchema section;

  /// The builder's "rail" style: the same tiles, scrolled sideways instead of wrapped. A grid of
  /// nine on a phone is three rows of thumbnails; a rail says "there is more" and costs one line.
  final bool rail;

  /// How wide a tile is for its height, its name with it, and how much of that the name takes.
  static const double _shape = .85;
  static const double _name = 24;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final side = SectionEdge.of(context);
    final columns = settings.forScreen(context, 'columns')?.clamp(1, 6) ??
        settings.integer('columns', 3).clamp(2, 4);
    final gap = section.type == 'interest_tiles'
        ? settings.moved('gap', untouched: 16)?.clamp(0, 64).toDouble() ??
            Dimensions.paddingSizeSmall
        : Dimensions.paddingSizeSmall;
    final high = settings.forScreen(context, 'height')?.clamp(80, 900);

    if (rail) {
      // Sized so the next tile peeks: a rail that ends flush at the screen edge reads as a grid
      // that happens to be one row, and nobody swipes it.
      final width = MediaQuery.sizeOf(context).width / (columns + 0.35);

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, block) in section.blocks.indexed) ...[
              if (index > 0) SizedBox(width: gap),
              SectionPart(
                index: index,
                child: SizedBox(
                  width: width,
                  child: _tile(context, block.settings,
                      high?.toDouble() ?? width / _shape),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final width = SectionColumns.widthOf(
        MediaQuery.sizeOf(context).width - side * 2, columns, gap);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: SectionColumns(
        columns: columns,
        gap: gap,
        children: [
          for (final block in section.blocks)
            _tile(context, block.settings,
                high?.toDouble() ?? math.max(40, width / _shape - _name)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, ThemeSettings settings, double height) {
    final style = ThemeStyle.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final corners = BorderRadius.circular(style.bannerRadius);
    final title = ContentSectionRenderer._nameOf(context, settings);
    final eyebrow = settings.string('eyebrow');
    final subtitle = settings.string('subtitle');

    final tile = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: corners,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: settings.string('image') != null
                ? ThemePicture(settings: settings)
                : ColoredBox(color: style.surface),
          ),
        ),
        if (eyebrow != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(eyebrow,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: small?.copyWith(color: style.mutedText, fontSize: 11)),
          ),
        if (title != null)
          Padding(
            padding: EdgeInsets.only(top: eyebrow == null ? 6 : 1),
            child: Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        if (subtitle != null)
          Text(subtitle,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: small?.copyWith(color: style.mutedText, fontSize: 11)),
      ],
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

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    const size = 74.0;

    return SizedBox(
      height: rowHeight(context, fixed: size + 8, letters: 36),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: section.blocks.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) {
          final settings = section.blocks[index].settings;
          final title = settings.string('title') ?? settings.string('label');

          final bubble = SizedBox(
            width: size + 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipOval(
                  child: SizedBox(
                    height: size,
                    width: size,
                    child: settings.string('image') != null
                        ? ThemePicture(settings: settings)
                        : ColoredBox(color: style.surface),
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
        },
      ),
    );
  }
}

/// Customer quotes, one card at a time.
class _TestimonialRail extends StatelessWidget {
  const _TestimonialRail({required this.section, this.compact = false});

  final ThemeSectionSchema section;

  /// The builder's "compact" style: tighter cards for a page where the quotes are seasoning,
  /// not the dish. ("wall" renders as cards too — a masonry wall has no phone-width reading.)
  final bool compact;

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
                      ? page * (compact ? 0.55 : 0.72)
                      : page / (columns.clamp(1, 3) + .2),
                  child: _Quote(settings: block.settings, lines: compact ? 2 : 4),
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(style.radius),
        border: Border.all(color: style.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (stars > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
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
              overflow: lines == null ? null : TextOverflow.ellipsis,
              style: small,
            ),
          if (author != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small?.copyWith(
                    fontWeight: FontWeight.w700, color: style.primary),
              ),
            ),
          if (product != null)
            Text(
              product,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small?.copyWith(color: style.mutedText),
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
          (question, _answerOf(block.settings)),
    ];

    return Column(
      children: [
        for (final (index, (question, answer)) in asked.indexed)
          SectionPart(
            index: index,
            child: Theme(
              // ExpansionTile draws its own dividers over the card border, which reads as a
              // double line on every row. Removing them here rather than restyling every row.
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              // A press is drawn on this, over whatever ground the section stands on.
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  title: Text(
                    question,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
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

String? _questionOf(ThemeSettings settings) =>
    settings.string('question') ?? settings.string('title');

String? _answerOf(ThemeSettings settings) =>
    settings.string('answer') ?? settings.string('body');

/// The way on from the questions: the link the merchant gave, or the shop's contacts where they
/// only wrote what the button says.
class _FaqMore extends StatelessWidget {
  const _FaqMore({required this.section, required this.child});

  final ThemeSectionSchema section;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final hasLink = ContentSectionRenderer._tappable(settings);
    final label = settings.string('button_text');
    if (label == null && !hasLink) return child;

    return Column(children: [
      child,
      Padding(
        padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 12,
            Dimensions.paddingSizeDefault, 0),
        child: SectionPart(
          index: section.blocks.length,
          child: LavkooButton(
            look: ThemeStyle.of(context).look,
            label: label ?? getTranslated('read_more', context) ?? '',
            isQuiet: true,
            onTap: () => hasLink
                ? ContentSectionRenderer._tap(context, settings)
                : RouterHelper.getContactUsScreenRoute(
                    action: RouteAction.push),
          ),
        ),
      ),
    ]);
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
  const _TestimonialWall({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: SectionColumns(
          columns:
              section.settings.forScreen(context, 'columns')?.clamp(1, 3) ?? 1,
          gap: Dimensions.paddingSizeSmall,
          children: [
            for (final block in section.blocks) _Quote(settings: block.settings),
          ],
        ),
      );
}

/// «ثقتكم بالأرقام» بنفس شكل الموقع: تم إزالة الكونتينر الخارجي، وأصبح السكرول يمتد لعرض الشاشة
class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.section});

  final ThemeSectionSchema section;

  /// حجم البطاقة الواحدة بالصف الأفقي.
  static const double _tileWidth = 130;
  static const double _tileHeight = 140;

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

    final side = SectionEdge.of(context);
    final columns = section.settings.forScreen(context, 'columns');
    Widget tile(int index) => SizedBox(
          height: _tileHeight,
          child: _StatTile(
            settings: blocks[index].settings,
            index: index,
            isDark: section.variant == 'dark',
            counts: section.settings.flag('animate', true),
          ),
        );

    if (columns != null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: SectionColumns(
          columns: columns.clamp(1, 4),
          gap: 10,
          children: [for (var i = 0; i < blocks.length; i++) tile(i)],
        ),
      );
    }

    // تم إزالة الـ Container الخارجي الذي كان يلف القائمة
    // وأصبح الـ ListView يمتد مباشرة مع إضافة الـ padding له لضمان هوامش مناسبة عند بداية ونهاية السكرول
    return SizedBox(
      height: _tileHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        itemCount: blocks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => SectionPart(
          index: i,
          child: SizedBox(width: _tileWidth, child: tile(i)),
        ),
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
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: image != null
                      ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CustomImageWidget(image: image, fit: BoxFit.contain),
                  )
                      : Icon(icon, color: palette.onPrimary, size: 25),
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

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: isStrip
          ? Row(children: [
              if (picture != null) ...[picture, const SizedBox(width: 12)],
              if (button != null) Expanded(child: button),
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (picture != null) picture,
                if (picture != null && button != null)
                  const SizedBox(height: 12),
                if (button != null) button,
              ],
            ),
    );
  }
}
