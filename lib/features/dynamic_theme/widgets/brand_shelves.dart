import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/running_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/taxonomy_entry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// The marks of the brands running past one after another, as on the website: a mark is read on its
/// own ground, and its name is told to whoever cannot see it.
class BrandStrip extends StatelessWidget {
  const BrandStrip({super.key, required this.entries, required this.onOpen});

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _size = 76;
  static const double _between = 14;

  /// How many fill the widest page twice over.
  static const int _least = 16;

  @override
  Widget build(BuildContext context) {
    final strip = WhileInSight(
        builder: (_) => RunningStrip(
              time: const Duration(seconds: 32),
              times: math.max(1, (_least / entries.length).ceil()),
              children: [
                for (final entry in entries)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: _between / 2),
                    child: _plate(entry),
                  ),
              ],
            ));
    // One that was asked to fill the page runs out of it on both sides.
    if (SectionEdge.of(context) == 0) return strip;

    return ShaderMask(
      // Both ends of it fade into the page.
      blendMode: BlendMode.dstIn,
      shaderCallback: (room) => const LinearGradient(
        stops: [0, .06, .94, 1],
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
      ).createShader(room),
      child: strip,
    );
  }

  Widget _plate(TaxonomyEntry entry) {
    const outline = RoundOutline(BorderRadius.all(Radius.circular(24)));

    return LavkooPress(
      onTap: () => onOpen(entry),
      outline: outline,
      label: entry.name,
      gives: .94,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: _size,
          child: LavkooWindow(
            outline: outline,
            child:
                LavkooMarkPlate(name: entry.name, mark: entry.image, air: 11),
          ),
        ),
      ),
    );
  }
}

/// The marks of the brands on panes of their own, each with its name under it.
class BrandGrid extends StatelessWidget {
  const BrandGrid({
    super.key,
    required this.section,
    required this.entries,
    required this.onOpen,
  });

  final ThemeSectionSchema section;
  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _gap = 10;

  /// The narrowest a pane is before there is one fewer beside it.
  static const double _least = 150;

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);
    final room = MediaQuery.sizeOf(context).width - edge * 2;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(
        columns: section.settings.forScreen(context, 'columns')?.clamp(1, 6) ??
            math.max(2, (room + _gap) ~/ (_least + _gap)),
        gap: _gap,
        isLevel: true,
        children: [
          for (final entry in entries)
            LavkooBrand(
              name: entry.name,
              mark: entry.image,
              onTap: () => onOpen(entry),
            ),
        ],
      ),
    );
  }
}
