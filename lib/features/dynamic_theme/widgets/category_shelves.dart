import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_photo_tile.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/taxonomy_entry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Things of one size in a row that is swiped.
class ShelfRail extends StatelessWidget {
  const ShelfRail({
    super.key,
    required this.count,
    required this.width,
    required this.item,
    this.height,
    this.gap = 12,
  });

  final int count;
  final double width;

  /// All are as high as the highest of them where nothing is said; they are then all built at once.
  final double? height;
  final double gap;
  final Widget Function(int index) item;

  @override
  Widget build(BuildContext context) {
    final edge = EdgeInsets.symmetric(horizontal: SectionEdge.of(context));

    return switch (height) {
      null => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: edge,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < count; index++) ...[
                  if (index > 0) SizedBox(width: gap),
                  _part(index),
                ],
              ],
            ),
          ),
        ),
      final height => SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: edge,
            itemCount: count,
            separatorBuilder: (_, __) => SizedBox(width: gap),
            itemBuilder: (_, index) =>
                Align(alignment: Alignment.topCenter, child: _part(index)),
          ),
        ),
    };
  }

  Widget _part(int index) => SectionPart(
      index: index, child: SizedBox(width: width, child: item(index)));
}

/// The number of [columns] a grid was given, or as many fewer, down to two, as it takes for no word
/// of its names to be cut in the middle on a narrow phone or under large text.
int columnsThatHoldWholeWords(
  BuildContext context, {
  required Iterable<String> names,
  required TextStyle? style,
  required int columns,
  required double Function(int columns) tileWidth,
}) {
  double widest = 0;
  for (final name in names) {
    final words = TextPainter(
      text: TextSpan(
          text: name, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    widest = math.max(widest, words.minIntrinsicWidth);
    words.dispose();
  }
  int fitting = columns;
  while (fitting > 2 && tileWidth(fitting) < widest) {
    fitting--;
  }

  return fitting;
}

/// The categories as arches in one row.
class ArchRail extends StatelessWidget {
  const ArchRail({super.key, required this.entries, required this.onOpen});

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  /// Three and the edge of a fourth on a phone, so that the row is seen to go on.
  static double widthOf(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * .255).clamp(88.0, 128.0);

  @override
  Widget build(BuildContext context) {
    final width = widthOf(context);

    return ShelfRail(
      count: entries.length,
      width: width,
      height: LavkooArch.heightOf(context, width,
          names: entries.map((entry) => entry.name)),
      item: (index) => _Arch(entries[index], onOpen, width: width),
    );
  }
}

class _Arch extends StatelessWidget {
  const _Arch(this.entry, this.onOpen, {required this.width});

  final TaxonomyEntry entry;
  final OpenEntry onOpen;
  final double width;

  @override
  Widget build(BuildContext context) => LavkooArch(
        name: entry.name,
        picture: entry.image,
        width: width,
        onTap: () => onOpen(entry),
      );
}

/// The categories as arches, as many beside each other as the merchant asked for.
class ArchGrid extends StatelessWidget {
  const ArchGrid({
    super.key,
    required this.section,
    required this.entries,
    required this.onOpen,
  });

  final ThemeSectionSchema section;
  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);
    double widthOf(int columns) => SectionColumns.widthOf(
        MediaQuery.sizeOf(context).width - edge * 2, columns, _gap);
    final columns = columnsThatHoldWholeWords(
      context,
      names: entries.map((entry) => entry.name),
      style: textBold.copyWith(fontSize: 13),
      columns: section.settings.forScreen(context, 'columns')?.clamp(1, 8) ??
          section.settings.integer('columns', 3).clamp(2, 4),
      tileWidth: widthOf,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(
        columns: columns,
        gap: _gap,
        children: [
          for (final entry in entries)
            _Arch(entry, onOpen, width: widthOf(columns)),
        ],
      ),
    );
  }
}

/// Round photographs in a row, each in a ring of light, with its name under it.
class MedalRail extends StatelessWidget {
  const MedalRail({
    super.key,
    required this.entries,
    required this.onOpen,
    this.areMarks = false,
  });

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  /// Whether the pictures are marks, which are shown whole on a plate of their own.
  final bool areMarks;

  static const double size = 78;
  static const double _width = size + 12;

  static TextStyle get _nameStyle =>
      textBold.copyWith(fontSize: 13, height: 1.3);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ShelfRail(
      count: entries.length,
      width: _width,
      height: size +
          8 +
          LavkooArch.highestOf(context, entries.map((entry) => entry.name),
              style: _nameStyle, width: _width, maxLines: 2),
      gap: 8,
      item: (index) {
        final entry = entries[index];

        return LavkooPress(
          onTap: () => onOpen(entry),
          outline: RoundOutline.all(size / 2),
          gives: .95,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LavkooMedal(
              size: size,
              child: areMarks
                  ? MarkPlate(entry: entry, air: size * .17)
                  : LavkooPictureOrLetter(
                      name: entry.name, picture: entry.image),
            ),
            const SizedBox(height: 8),
            Text(
              entry.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textDirection: directionOf(entry.name),
              style: _nameStyle.copyWith(color: look.garden.secondInk),
            ),
          ]),
        );
      },
    );
  }
}

/// A mark whole on a plate of ivory, where any mark can be read, or the name's first letter.
class MarkPlate extends StatelessWidget {
  const MarkPlate({super.key, required this.entry, this.air = 10});

  final TaxonomyEntry entry;

  /// Between the mark and the edge of its plate.
  final double air;

  static const Color ivory = Color(0xFFFFFDF7);

  @override
  Widget build(BuildContext context) => entry.image == null
      ? LavkooLetter(entry.name)
      : ColoredBox(
          color: ivory,
          child: Padding(
            padding: EdgeInsets.all(air),
            child: LavkooPictureOrLetter(
                name: entry.name, picture: entry.image, fit: BoxFit.contain),
          ),
        );
}

/// The categories as pills that are swiped away under the finger or wrap, each with a small round
/// photograph: every name can be read at once.
class CategoryPills extends StatelessWidget {
  const CategoryPills({super.key, required this.entries, required this.onOpen});

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _photo = 36;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final (index, entry) in entries.indexed)
              SectionPart(index: index, child: _pill(context, entry)),
          ],
        ),
      );

  Widget _pill(BuildContext context, TaxonomyEntry entry) {
    final look = LavkooLook.of(context);
    const outline = RoundOutline(BorderRadius.all(Radius.circular(24)));

    return LavkooPress(
      onTap: () => onOpen(entry),
      outline: outline,
      gives: .96,
      child: DecoratedBox(
        decoration: PaneDecoration.of(look, outline: outline),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(5, 5, 16, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox.square(
              dimension: _photo,
              child: LavkooWindow(
                outline: RoundOutline.all(_photo / 2),
                child: LavkooPictureOrLetter(
                    name: entry.name, picture: entry.image),
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: LavkooName(entry.name,
                  style: textBold.copyWith(
                      fontSize: 14, height: 1.3, color: look.palette.text)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The categories on panes that give the name the room, a small arch before it and the way in after
/// it.
class CategoryNameCards extends StatelessWidget {
  const CategoryNameCards({
    super.key,
    required this.section,
    required this.entries,
    required this.onOpen,
  });

  final ThemeSectionSchema section;
  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _arch = 44;
  static const double _gap = 10;

  /// Beside the name in a pane: its air, the arch and the chevron.
  static const double _beside = _arch + 10 + 20 + 20;

  static TextStyle get _nameStyle =>
      textBold.copyWith(fontSize: 14, height: 1.3);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final page = MediaQuery.sizeOf(context).width;
    final edge = SectionEdge.of(context);
    final fitting = columnsThatHoldWholeWords(
      context,
      names: entries.map((entry) => entry.name),
      style: _nameStyle,
      columns: section.settings.forScreen(context, 'columns')?.clamp(1, 4) ??
          (page < 600 ? 2 : 3),
      tileWidth: (columns) =>
          SectionColumns.widthOf(page - edge * 2, columns, _gap) - _beside,
    );
    // Large letters are given the whole row before a word of them is cut.
    final columns =
        fitting == 2 && MediaQuery.textScalerOf(context).scale(1) > 1.4
            ? 1
            : fitting;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(
        columns: columns,
        gap: _gap,
        isLevel: columns > 1,
        children: [
          for (final entry in entries)
            LavkooPane(
              onTap: () => onOpen(entry),
              outline: RoundOutline(look.innerCorners),
              padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 8, 10),
              child: Row(children: [
                LavkooNiche(
                  width: _arch,
                  height: _arch * 1.24,
                  child: LavkooPictureOrLetter(
                      name: entry.name, picture: entry.image),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LavkooName(entry.name,
                      maxLines: 3,
                      style: _nameStyle.copyWith(color: look.palette.text)),
                ),
                Icon(forwardChevron(context),
                    size: 20, color: look.palette.mutedText),
              ]),
            ),
        ],
      ),
    );
  }
}

/// The categories as wide rows, the name of each on one side and its photograph melting into the
/// row from the other.
class CategoryRows extends StatelessWidget {
  const CategoryRows({
    super.key,
    required this.section,
    required this.entries,
    required this.onOpen,
  });

  final ThemeSectionSchema section;
  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _height = 116;
  static const double _photo = 148;

  /// The colours a row stands on, one after the other.
  List<Color> _tones(LavkooLook look) {
    Color tint(Color color, double part) =>
        Color.alphaBlend(color.withValues(alpha: part), look.palette.surface);

    return section.settings.string('row_colors') == 'palette_in_turn'
        ? [
            tint(look.garden.sand, .24),
            tint(look.garden.good, .18),
            tint(look.palette.highlight, .3),
            look.palette.surfaceAlt,
          ]
        : [look.garden.paneOver];
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final tones = _tones(look);
    final isPhone = MediaQuery.sizeOf(context).width < 768;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionColumns(
        columns: isPhone
            ? 1
            : section.settings.integer('row_columns', 2).clamp(1, 3),
        gap: isPhone ? 10 : 16,
        isLevel: true,
        children: [
          for (final (index, entry) in entries.indexed)
            _row(context, look, entry, tones[index % tones.length]),
        ],
      ),
    );
  }

  Widget _row(
      BuildContext context, LavkooLook look, TaxonomyEntry entry, Color tone) {
    final outline = RoundOutline(look.cardCorners);

    return LavkooPress(
      onTap: () => onOpen(entry),
      outline: outline,
      child: DecoratedBox(
        decoration: PaneDecoration(
          outline: outline,
          fill: LinearGradient(colors: [tone, tone]),
          edge: look.garden.edge,
          line: look.garden.line,
          lineWidth: look.shape.borderWidth,
          shade: PaneDecoration.paneShade(look),
        ),
        child: ClipRRect(
          borderRadius: look.cardCorners,
          child: Stack(children: [
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: 0,
              width: _photo,
              child: _MeltingPhoto(entry: entry, into: tone),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _height),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                    20, 16, _photo * .72, 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: LavkooName(entry.name,
                      maxLines: 3,
                      style: textBold.copyWith(
                          color: look.palette.text,
                          fontSize: 19,
                          height: 1.35,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A photograph at the far end of a row, whose near side goes out into the colour of the row.
class _MeltingPhoto extends StatelessWidget {
  const _MeltingPhoto({required this.entry, required this.into});

  final TaxonomyEntry entry;
  final Color into;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [
              into,
              into.withValues(alpha: .55),
              into.withValues(alpha: 0)
            ],
            stops: const [0, .26, .62],
          ),
        ),
        child: LavkooPictureOrLetter(name: entry.name, picture: entry.image),
      );
}

/// The categories as photographs in sizes that take turns, six by six: a large one, two small ones,
/// a wide one, and two small ones again. Whatever is left alone in its row has all of it.
class CategoryMosaic extends StatelessWidget {
  const CategoryMosaic(
      {super.key, required this.entries, required this.onOpen});

  final List<TaxonomyEntry> entries;
  final OpenEntry onOpen;

  static const double _gap = 10;
  static const double _low = 172;
  static const int _inATurn = 6;

  @override
  Widget build(BuildContext context) {
    // Large letters are given the room they need over the photograph.
    final low = _low + (MediaQuery.textScalerOf(context).scale(17) - 17) * 3;
    final isWide = MediaQuery.sizeOf(context).width >= 600;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(children: [
        for (var first = 0; first < entries.length; first += _inATurn) ...[
          if (first > 0) const SizedBox(height: _gap),
          ...isWide ? _wide(first, low) : _narrow(first, low),
        ],
      ]),
    );
  }

  /// Those from [first] that there are, [most] at most.
  List<int> _from(int first, int most) => [
        for (var at = first; at < math.min(first + most, entries.length); at++)
          at
      ];

  Widget _tile(int at) => SectionPart(
        index: at,
        child: _PhotoOfCategory(entry: entries[at], onOpen: onOpen),
      );

  Widget _row(List<int> places, double height) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (count, at) in places.indexed) ...[
              if (count > 0) const SizedBox(width: _gap),
              Expanded(child: _tile(at)),
            ],
          ],
        ),
      );

  Iterable<Widget> _spaced(List<Widget> rows) sync* {
    for (final (at, row) in rows.indexed) {
      if (at > 0) yield const SizedBox(height: _gap);
      yield row;
    }
  }

  Iterable<Widget> _narrow(int first, double low) {
    final pairs = [
      (_from(first, 1), low * 1.5),
      (_from(first + 1, 2), low),
      (_from(first + 3, 1), low),
      (_from(first + 4, 2), low),
    ];
    return _spaced([
      for (final (places, height) in pairs)
        if (places.isNotEmpty) _row(places, height),
    ]);
  }

  /// Where there is room, the small ones stand beside the large one.
  Iterable<Widget> _wide(int first, double low) {
    final small = _from(first + 1, 2);
    final broad = _from(first + 3, 1);
    final last = _from(first + 4, 2);

    return _spaced([
      SizedBox(
        height: low * 2 + _gap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _tile(first)),
            if (small.isNotEmpty) ...[
              const SizedBox(width: _gap),
              Expanded(
                child: Column(children: [
                  Expanded(child: _row(small, double.infinity)),
                  if (broad.isNotEmpty) ...[
                    const SizedBox(height: _gap),
                    Expanded(child: _row(broad, double.infinity)),
                  ],
                ]),
              ),
            ],
          ],
        ),
      ),
      if (last.isNotEmpty) _row(last, low),
    ]);
  }
}

class _PhotoOfCategory extends StatelessWidget {
  const _PhotoOfCategory({required this.entry, required this.onOpen});

  final TaxonomyEntry entry;
  final OpenEntry onOpen;

  @override
  Widget build(BuildContext context) => LavkooPhotoTile(
        onTap: () => onOpen(entry),
        photo: LavkooPictureOrLetter(name: entry.name, picture: entry.image),
        words: Row(children: [
          Expanded(
            child: LavkooName(entry.name,
                style: textBold.copyWith(
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                    color: LavkooLook.of(context).night.palette.text)),
          ),
          Icon(forwardChevron(context),
              size: 20, color: LavkooLook.of(context).night.garden.sandText),
        ]),
      );
}
