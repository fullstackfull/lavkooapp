import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/taxonomy_entry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

TextStyle get _nameStyle => textBold.copyWith(fontSize: 14, height: 1.35);
TextStyle get _statsStyle => textRegular.copyWith(fontSize: 13, height: 1.35);

double _lineOf(BuildContext context, TextStyle style) =>
    MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;

/// What a shop says of itself under its name: its rating where shoppers gave one, and how much it
/// sells.
class ShopStats extends StatelessWidget {
  const ShopStats({super.key, required this.entry, this.withReviews = false});

  final TaxonomyEntry entry;

  /// Whether the rating is told with how many gave it, and only then.
  final bool withReviews;

  static double heightOf(BuildContext context) => _lineOf(context, _statsStyle);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final style = _statsStyle.copyWith(color: look.palette.mutedText);
    final rating = entry.rating ?? 0;
    final reviews = entry.reviewCount ?? 0;
    final hasRating = rating > 0 && (!withReviews || reviews > 0);
    final count = entry.productCount ?? 0;

    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (hasRating) ...[
        Icon(Icons.star_rounded, size: 16, color: look.garden.sand),
        const SizedBox(width: 3),
        Text(
            withReviews
                ? '${rating.toStringAsFixed(1)} ($reviews)'
                : rating.toStringAsFixed(1),
            textDirection: TextDirection.ltr,
            style: style),
        if (count > 0) const SizedBox(width: 12),
      ],
      if (count > 0)
        Flexible(
          child: Text(countedWords(context, count, 'items'),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
    ]);
  }
}

/// Shops as the fronts of one street: the name of each on its board, an awning in the colour of its own cloth, what it shows in its window
/// and its mark hung out at the side. What it says of itself stands on the pavement before it.
///
/// Everything on it is what the shop publishes itself: the seal of an official shop is the platform's own `author_type`, a rating
/// appears only where reviews stand behind it, and what is absent takes its line with it.
class ShopStreet extends StatelessWidget {
  const ShopStreet({
    super.key,
    required this.entries,
    required this.onOpen,
    required this.width,
    this.showStats = true,
    this.isLarge = false,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;
  final double width;
  final bool showStats;

  /// Whether each has a larger window and its own way in.
  final bool isLarge;

  static const double _between = 20;

  /// The narrowest a front can be with a name that is still read.
  static const double narrowest = 136;

  static double _windowOf(bool isLarge) => isLarge ? 128 : 96;

  @override
  Widget build(BuildContext context) => ShelfRail(
        count: entries.length,
        width: width,
        gap: _between,
        item: (index) => _front(context, entries[index]),
      );

  Widget _front(BuildContext context, TaxonomyEntry entry) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: () => onOpen(entry),
      outline: RoundOutline.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ShopFront(
          name: entry.name,
          cover: entry.cover ?? '',
          mark: entry.image ?? '',
          isOfficial: entry.official,
          shut: entry.closed
              ? getTranslated('temporarily_closed', context)
              : null,
          window: _windowOf(isLarge),
          nameSize: isLarge ? 18 : 15,
          isSmall: !isLarge,
        ),
        LightOnTheFloor(height: 16, strength: entry.closed ? 0 : 1),
        if (isLarge && entry.official)
          Text(getTranslated('official_store', context) ?? '',
              textAlign: TextAlign.center,
              style: _statsStyle.copyWith(
                  fontWeight: FontWeight.w600, color: look.palette.success)),
        if (showStats)
          Align(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ShopStats(entry: entry, withReviews: isLarge)),
          ),
        if (isLarge) ...[
          const SizedBox(height: 10),
          const Spacer(),
          LavkooButton(
            look: look,
            label: getTranslated('visit_store', context) ?? '',
            isQuiet: true,
            height: 44,
            fontSize: 14,
            onTap: () => onOpen(entry),
          ),
        ],
      ]),
    );
  }

  /// The shape of one front while the shops are on their way.
  static double heightOf(bool isLarge) =>
      _windowOf(isLarge) + (isLarge ? 160 : 90);
}

/// Shops as the stalls of a market: the mark of each on its counter under an awning, its name below.
class ShopStalls extends StatelessWidget {
  const ShopStalls({
    super.key,
    required this.entries,
    required this.onOpen,
    this.showStats = false,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;
  final bool showStats;

  static const double width = 112;
  static const double height = 104;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ShelfRail(
      count: entries.length,
      width: width,
      gap: 18,
      item: (index) {
        final entry = entries[index];

        return LavkooPress(
          onTap: () => onOpen(entry),
          outline: RoundOutline(look.innerCorners),
          child: Column(children: [
            _Stall(entry, width: width, height: height, awning: 30),
            const SizedBox(height: 8),
            LavkooName(entry.name,
                isCentred: true,
                style: _nameStyle.copyWith(color: look.palette.text)),
            if (showStats) ...[
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: ShopStats(entry: entry)),
            ],
          ]),
        );
      },
    );
  }
}

/// The mark of a shop between two posts, an awning over it and a counter under it.
class _Stall extends StatelessWidget {
  const _Stall(this.entry,
      {required this.width, required this.height, required this.awning});

  final TaxonomyEntry entry;
  final double width;
  final double height;
  final double awning;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    final post = width * .05;
    final counter = height * .07;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(children: [
        Positioned.fill(
          left: post,
          right: post,
          top: awning * .4,
          bottom: counter,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
                border: Border.symmetric(
                    vertical: BorderSide(color: garden.sand, width: 1.4))),
            child: LavkooMarkPlate.filled(name: entry.name, mark: entry.image),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: counter,
          child: DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [garden.sandBright, garden.sand]),
                borderRadius: BorderRadius.circular(3)),
          ),
        ),
        Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: awning,
            child: ShopAwning(name: entry.name)),
      ]),
    );
  }
}

/// Shops in a list that is read rather than looked at, on one pane.
class ShopList extends StatelessWidget {
  const ShopList({
    super.key,
    required this.entries,
    required this.onOpen,
    this.showStats = false,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: LavkooPane(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          for (final (index, entry) in entries.indexed) ...[
            if (index > 0)
              Container(
                height: 1,
                margin: const EdgeInsetsDirectional.only(start: 84, end: 16),
                color: look.garden.line,
              ),
            SectionPart(index: index, child: _row(context, look, entry)),
          ],
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, LavkooLook look, TaxonomyEntry entry) =>
      LavkooPress(
        onTap: () => onOpen(entry),
        outline: RoundOutline(look.innerCorners),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 9, 12, 9),
          child: Row(children: [
            _Stall(entry, width: 58, height: 56, awning: 17),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LavkooName(entry.name,
                      maxLines: 1,
                      style: _nameStyle.copyWith(
                          fontSize: 15, color: look.palette.text)),
                  if (showStats) ShopStats(entry: entry),
                ],
              ),
            ),
            Icon(forwardChevron(context),
                size: 20, color: look.palette.mutedText),
          ]),
        ),
      );
}
