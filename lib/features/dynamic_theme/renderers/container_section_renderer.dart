import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/icon_and_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// One to four areas beside each other, each with a few simple things in it: words, a picture, the
/// lines of a list, buttons.
///
/// The server sends one flat list. A block called `area` opens an area, and what comes after it
/// stands in it until the next one.
class ContainerSectionRenderer extends SectionRenderer {
  const ContainerSectionRenderer();

  @override
  List<String> get types => const ['container'];

  @override
  bool canRender(ThemeSectionSchema section) => _Area.of(section).isNotEmpty;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      ThemeSectionShell(
        section: section,
        hasParts: true,
        child: _Areas(section: section, areas: _Area.of(section)),
      );
}

const ThemeActionResolver _actions = ThemeActionResolver();

/// What an area is set to, and the things in it that have something to show.
class _Area {
  _Area(this.settings);

  final ThemeSettings settings;
  final List<ThemeBlock> pieces = [];

  static const int _most = 4;

  int get share => settings.integer('share', 1).clamp(1, 3);

  /// The areas of [section] that somebody filled. Things before the first area stand in one of
  /// their own, and what follows a fifth stands in the fourth, as on the website.
  static List<_Area> of(ThemeSectionSchema section) {
    final areas = <_Area>[];
    for (final block in section.blocks) {
      if (block.type == 'area') {
        if (areas.length < _most) areas.add(_Area(block.settings));
        continue;
      }
      if (areas.isEmpty) areas.add(_Area(ThemeSettings.empty));
      if (_isFilled(block)) areas.last.pieces.add(block);
    }
    return [
      for (final area in areas)
        if (area.pieces.isNotEmpty) area,
    ];
  }

  static bool _isFilled(ThemeBlock block) {
    final settings = block.settings;
    return switch (block.type) {
      'text' =>
        (settings.string('title') ?? settings.string('content')) != null,
      'picture' ||
      'usp' =>
        (settings.string('title') ?? _pictureOf(settings)) != null,
      'button' => settings.string('title') != null &&
          _actions.isNavigable(settings.action),
      _ => false,
    };
  }

  static String? _pictureOf(ThemeSettings settings) =>
      settings.string('image') ?? settings.string('image_mobile');

  /// The same things, where buttons and lines of a list that follow one another are one.
  List<List<ThemeBlock>> get groups {
    final groups = <List<ThemeBlock>>[];
    for (final piece in pieces) {
      final isOneMore = groups.isNotEmpty &&
          groups.last.first.type == piece.type &&
          const {'usp', 'button'}.contains(piece.type);
      isOneMore ? groups.last.add(piece) : groups.add([piece]);
    }
    return groups;
  }
}

class _Areas extends StatelessWidget {
  const _Areas({required this.section, required this.areas});

  final ThemeSectionSchema section;
  final List<_Area> areas;

  /// Where three or four areas stand in one row, and where letters are too large for two halves of
  /// a phone.
  static const double _wide = 992;
  static const double _large = 1.4;

  int _columns(BuildContext context) {
    final page = MediaQuery.sizeOf(context).width;
    if (page >= 600) {
      return areas.length > 2 && page < _wide ? 2 : areas.length;
    }
    final isTwo = section.settings.string('on_a_phone') == 'two' &&
        MediaQuery.textScalerOf(context).scale(1) <= _large;
    return isTwo ? math.min(2, areas.length) : 1;
  }

  @override
  Widget build(BuildContext context) {
    final gap = section.settings.integer('gap', 20).clamp(0, 80).toDouble();
    final columns = _columns(context);
    // Where they stand in rows under one another, they share each row alike.
    final hasShares =
        columns == areas.length && MediaQuery.sizeOf(context).width >= 600;
    final shares = [
      for (final area in areas.take(columns)) hasShares ? area.share : 1,
    ];
    final whole = shares.fold(0, (sum, share) => sum + share);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: LayoutBuilder(builder: (context, box) {
        final room = box.maxWidth - gap * (columns - 1);
        return SectionColumns(
          columns: columns,
          gap: gap,
          shares: shares,
          isLevel: columns > 1,
          children: [
            for (final (index, area) in areas.indexed)
              _AreaView(
                section: section,
                area: area,
                width: room * shares[index % columns] / whole,
              ),
          ],
        );
      }),
    );
  }
}

class _AreaView extends StatelessWidget {
  const _AreaView(
      {required this.section, required this.area, required this.width});

  final ThemeSectionSchema section;
  final _Area area;
  final double width;

  static const double _between = 18;

  /// The least air in a card, and the most of an area's width that is given to air on one side.
  static const double _inCard = 20;
  static const double _mostAir = .2;

  /// Below this the words of a list have no room beside their sign.
  static const double _narrow = 150;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final settings = area.settings;
    final ground = style.color(settings.string('background'));
    final ink = ground == null ? null : style.inkOn(ground);
    final isCard = ground == null && section.variant == 'card';
    final asked = settings.integer('padding', 0).clamp(0, 64).toDouble();
    final inside =
        math.min(isCard ? math.max(asked, _inCard) : asked, width * _mostAir);
    final side = SectionSide.of(
        SectionSide.values.any((s) => s.name == settings.string('alignment'))
            ? settings
            : section.settings);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(inside),
      decoration: ground != null
          ? BoxDecoration(color: ground, borderRadius: look.cardCorners)
          : isCard
              ? PaneDecoration.of(look)
              : null,
      child: Column(
        mainAxisAlignment: switch (settings.string('vertical')) {
          'middle' => MainAxisAlignment.center,
          'bottom' => MainAxisAlignment.end,
          _ => MainAxisAlignment.start,
        },
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, group) in area.groups.indexed) ...[
            if (index > 0) const SizedBox(height: _between),
            switch (group.first.type) {
              'button' => _buttons(context, group, side, ground, ink),
              'usp' => _list(context, group, ink,
                  isNarrow: width - inside * 2 < _narrow),
              'picture' => _picture(context, group.first.settings, side, ink),
              _ => _words(context, group.first.settings, side, ink),
            },
          ],
        ],
      ),
    );
  }

  Widget _words(
      BuildContext context, ThemeSettings words, SectionSide side, Color? ink) {
    final style = ThemeStyle.of(context);
    final type = style.look.typography;
    final title = words.string('title');
    final content = words.string('content');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Semantics(
            header: true,
            child: Text(title,
                textDirection: directionOf(title),
                textAlign: side.linesIn(context),
                style: TextStyle(
                    color: ink ?? style.textPrimary,
                    fontSize: 21,
                    height: 1.35,
                    fontWeight: type.headingWeight)),
          ),
        if (title != null && content != null) const SizedBox(height: 8),
        if (content != null)
          Text(content,
              textDirection: directionOf(content),
              textAlign: side.linesIn(context),
              style: TextStyle(
                  color: ink ?? style.mutedText,
                  fontSize: 16,
                  height: type.lineHeight)),
      ],
    );
  }

  Widget _picture(BuildContext context, ThemeSettings picture, SectionSide side,
      Color? ink) {
    final style = ThemeStyle.of(context);
    final corners = style.look.cardCorners;
    final caption = picture.string('title');
    final hasPicture = _Area._pictureOf(picture) != null;

    final whole = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasPicture)
          ClipRRect(
            borderRadius: corners,
            child: AspectRatio(
              aspectRatio: style.look.layout.imageAspect,
              child: ThemePicture(settings: picture, section: section.settings),
            ),
          ),
        if (hasPicture && caption != null) const SizedBox(height: 10),
        if (caption != null)
          Text(caption,
              textDirection: directionOf(caption),
              textAlign: side.linesIn(context),
              style: TextStyle(
                  color: ink ?? style.mutedText, fontSize: 14, height: 1.5)),
      ],
    );

    return _leading(context, picture, corners, whole);
  }

  Widget _list(BuildContext context, List<ThemeBlock> lines, Color? ink,
          {required bool isNarrow}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, line) in lines.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            _leading(
              context,
              line.settings,
              ThemeStyle.of(context).look.innerCorners,
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: IconAndWords(
                  settings: line.settings,
                  titleColor: ink,
                  subtitleColor: ink,
                  signColor: ink,
                  signGround: ink?.withValues(alpha: .12),
                  isNarrow: isNarrow,
                ),
              ),
            ),
          ],
        ],
      );

  Widget _buttons(BuildContext context, List<ThemeBlock> buttons,
          SectionSide side, Color? ground, Color? ink) =>
      Wrap(
        alignment: side.wrap,
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final button in buttons)
            if (_button(context, button.settings, ground, ink)
                case final drawn?)
              drawn,
        ],
      );

  /// On a colour of its own the button is drawn in the letters' colour: the look's might not be seen
  /// there. A look of outlined buttons has no filled one to colour.
  Widget? _button(
      BuildContext context, ThemeSettings button, Color? ground, Color? ink) {
    final isOutlined = ground != null &&
        ThemeStyle.of(context).look.components.button == LookButton.outline;
    final kind = switch (button.string('style')) {
      'quiet' => ThemeButtonKind.quiet,
      'underlined' => ThemeButtonKind.underlined,
      'outline' => ThemeButtonKind.outline,
      _ when isOutlined => ThemeButtonKind.outline,
      _ => ThemeButtonKind.primary,
    };

    return ThemeButton.of(
      context,
      button,
      labelKey: 'title',
      usual: 'read_more',
      kind: kind,
      color: kind == ThemeButtonKind.outline ? null : ink,
      ink: kind == ThemeButtonKind.primary ? ground : ink,
    );
  }

  /// [child], which leads where the link of [thing] does, if anywhere.
  Widget _leading(BuildContext context, ThemeSettings thing,
      BorderRadius corners, Widget child) {
    if (!_actions.isNavigable(thing.action)) return child;

    return Semantics(
      link: true,
      child: InkWell(
        borderRadius: corners,
        onTap: () => _actions.go(context, thing.action),
        child: child,
      ),
    );
  }
}
