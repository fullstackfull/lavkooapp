import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The house wall of the brands: their enamel plates, laid like bricks, so that no joint runs through.
class BrandWall extends StatelessWidget {
  const BrandWall({super.key, required this.brands, required this.onOpen});

  final List<BrandModel> brands;
  final ValueChanged<BrandModel> onOpen;

  /// The least room a row needs for every plate in it.
  static const double _least = 180;
  static const double _joint = 10;

  /// A wide plate beside narrow ones.
  static const int _wide = 7;
  static const int _narrow = 5;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, room) {
          final across = math.max(2, room.crossAxisExtent ~/ _least);

          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(LavkooPage.gutter, 4, 16, 0),
            sliver: SliverList.separated(
              itemCount: (brands.length / across).ceil(),
              separatorBuilder: (_, __) => const SizedBox(height: _joint),
              itemBuilder: (context, row) {
                final first = row * across;
                final inRow = brands.sublist(
                    first, math.min(first + across, brands.length));

                return IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (at, brand) in inRow.indexed) ...[
                          if (at > 0) const SizedBox(width: _joint),
                          Expanded(
                            flex: at == row % across ? _wide : _narrow,
                            child: _Plate(
                                brand: brand,
                                isWide: at == row % across,
                                onTap: () => onOpen(brand)),
                          ),
                        ],
                      ]),
                );
              },
            ),
          );
        },
      );
}

/// An enamel plate with a screw at either side, the mark on it as the brand draws it, and what it is called and how much there is of it: under
/// the mark on a narrow plate, beside a larger one on a wide plate.
class _Plate extends StatelessWidget {
  const _Plate(
      {required this.brand, required this.isWide, required this.onTap});

  final BrandModel brand;
  final bool isWide;
  final VoidCallback onTap;

  static const double _corner = 16;
  static const double _screw = 6;
  static const double _screwIn = 8;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final screw = SizedBox.square(
      dimension: _screw,
      child: DecoratedBox(
        decoration:
            BoxDecoration(color: look.garden.sand, shape: BoxShape.circle),
      ),
    );

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline.all(_corner),
      label: brand.name,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LavkooMarkPlate.ivory,
          borderRadius: BorderRadius.circular(_corner),
          border: Border.all(color: look.garden.sand.withValues(alpha: .6)),
          boxShadow: PaneDecoration.paneShade(look),
        ),
        // White enamel would be the brightest lamp of a dark page.
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            color: look.isDark ? LavkooWindow.nightShade : null,
            borderRadius: BorderRadius.circular(_corner),
          ),
          child: Stack(fit: StackFit.passthrough, children: [
            PositionedDirectional(top: _screwIn, start: _screwIn, child: screw),
            PositionedDirectional(top: _screwIn, end: _screwIn, child: screw),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              child: isWide ? _beside : _under,
            ),
          ]),
        ),
      ),
    );
  }

  Widget get _beside => Row(children: [
        _Mark(brand, size: 92),
        const SizedBox(width: 12),
        Expanded(child: _Words(brand, isBeside: true)),
      ]);

  Widget get _under => Column(children: [
        _Mark(brand, size: 72),
        const SizedBox(height: 8),
        Expanded(child: Center(child: _Words(brand, isBeside: false))),
      ]);
}

/// The mark, square as it was drawn, with corners as soft as those of the plate.
class _Mark extends StatelessWidget {
  const _Mark(this.brand, {required this.size});

  final BrandModel brand;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * .2),
        child: SizedBox.square(
          dimension: size,
          child: LavkooMarkPlate(
              name: brand.name ?? '', mark: brand.displayImageUrl, air: 0),
        ),
      );
}

class _Words extends StatelessWidget {
  const _Words(this.brand, {required this.isBeside});

  final BrandModel brand;
  final bool isBeside;

  @override
  Widget build(BuildContext context) {
    // The plate is ivory by day and by night, and so its ink is that of the day.
    final ink = LavkooLook.of(context).experience.light;
    final name = brand.name ?? '';
    final count = brand.brandProductsCount ?? 0;
    final align = isBeside ? beginningOf(context) : TextAlign.center;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LavkooWholeWords(Text(name,
            textAlign: align,
            textDirection: directionOf(name),
            style: textBold.copyWith(
                fontSize: isBeside ? 17 : 15, height: 1.3, color: ink.text))),
        if (count > 0)
          Text(countedWords(context, count, 'items'),
              textAlign: align,
              style: textRegular.copyWith(
                  fontSize: 13, height: 1.6, color: ink.mutedText)),
      ],
    );
  }
}
