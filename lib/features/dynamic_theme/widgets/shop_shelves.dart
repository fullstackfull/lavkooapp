import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/taxonomy_entry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

TextStyle get _nameStyle => textBold.copyWith(fontSize: 14, height: 1.35);
TextStyle get _storeStyle => textBold.copyWith(fontSize: 17, height: 1.35);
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

/// Shops, or brands, as photographs in a row with the name on the pane under each.
class ShopRail extends StatelessWidget {
  const ShopRail({
    super.key,
    required this.entries,
    required this.onOpen,
    required this.width,
    required this.photoHeight,
    this.showStats = false,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;
  final double width;
  final double photoHeight;
  final bool showStats;

  static const double _air = 12;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ShelfRail(
      count: entries.length,
      width: width,
      item: (index) {
        final entry = entries[index];

        return LavkooPane(
          onTap: () => onOpen(entry),
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: look.cardCorners,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: photoHeight,
                  child: LavkooPictureOrLetter(
                      name: entry.name, picture: entry.image),
                ),
                Padding(
                  padding: const EdgeInsets.all(_air),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LavkooName(entry.name,
                          maxLines: 1,
                          style: _nameStyle.copyWith(color: look.palette.text)),
                      if (showStats) ...[
                        const SizedBox(height: 2),
                        SizedBox(
                          height: ShopStats.heightOf(context),
                          child: ShopStats(entry: entry),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A shop as a store rather than a logo.
///
/// Everything on it is data the shop already publishes — the merchant's own banner, their logo, how
/// many products they carry, what shoppers rated them, whether they are open. Nothing is inferred:
/// the badge of an official shop is the platform's own `author_type`, and a rating appears only
/// when reviews exist. Each absent field simply removes its own line.
class StorefrontRail extends StatelessWidget {
  const StorefrontRail({
    super.key,
    required this.entries,
    required this.onOpen,
    this.showStats = true,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;
  final bool showStats;

  static const double _width = 262;
  static const double _cover = 112;
  static const double _logo = 58;
  static const double _over = 30;
  static const double _air = 14;
  static const double _button = 44;

  @override
  Widget build(BuildContext context) => ShelfRail(
        count: entries.length,
        width: _width,
        item: (index) => _storefront(context, entries[index]),
      );

  Widget _storefront(BuildContext context, TaxonomyEntry entry) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      onTap: () => onOpen(entry),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: look.cardCorners,
        child: Stack(children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _cover,
            child: switch (entry.cover) {
              null => LavkooDrawnStage(seed: seedOf(entry.name)),
              final cover =>
                LavkooPictureOrLetter(name: entry.name, picture: cover),
            },
          ),
          if (entry.closed)
            PositionedDirectional(
              top: 10,
              end: 10,
              child: LavkooTag(
                  getTranslated('temporarily_closed', context) ?? '',
                  color: const Color(0xE603110B),
                  ink: look.night.palette.text),
            ),
          Padding(
            padding:
                const EdgeInsets.fromLTRB(_air, _cover - _over, _air, _air),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LavkooNiche(
                  width: _logo,
                  height: _logo * 1.18,
                  child: LavkooMarkPlate.filled(
                      name: entry.name, mark: entry.image),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Flexible(
                    child: LavkooName(entry.name,
                        maxLines: 1,
                        style: _storeStyle.copyWith(color: look.palette.text)),
                  ),
                  if (entry.official) ...[
                    const SizedBox(width: 5),
                    Icon(Icons.verified_rounded,
                        size: 17, color: look.garden.good),
                  ],
                ]),
                if (entry.official)
                  Text(getTranslated('official_store', context) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _statsStyle.copyWith(color: look.palette.success)),
                if (showStats) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    height: ShopStats.heightOf(context),
                    child: ShopStats(entry: entry, withReviews: true),
                  ),
                ],
                const SizedBox(height: 12),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: LavkooButton(
                    look: look,
                    label: getTranslated('visit_store', context) ?? '',
                    isQuiet: true,
                    height: _button,
                    fontSize: 14,
                    onTap: () => onOpen(entry),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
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
                margin: const EdgeInsetsDirectional.only(start: 74, end: 16),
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
            LavkooNiche(
              width: 48,
              height: 58,
              child:
                  LavkooMarkPlate.filled(name: entry.name, mark: entry.image),
            ),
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
