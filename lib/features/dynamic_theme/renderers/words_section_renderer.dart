import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/folded_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/merchant_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/scene_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The sections a merchant writes themselves: words, a heading, buttons, a line between two things,
/// columns, tabs, a clock to a day of their own, and the shop's accounts elsewhere.
///
/// Everything they draw is in the payload.
class WordsSectionRenderer extends SectionRenderer {
  const WordsSectionRenderer();

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  List<String> get types => const [
        'rich_text',
        'section_heading',
        'button_group',
        'divider',
        'content_columns',
        'content_tabs',
        'countdown',
        'social_links',
        'quote',
      ];

  @override
  bool canRender(ThemeSectionSchema section) {
    final settings = section.settings;
    return switch (section.type) {
      'rich_text' => settings.string('content') != null,
      'section_heading' =>
        (section.title ?? section.eyebrow ?? section.subtitle) != null,
      'button_group' => section.blocks
          .any((block) => _actions.isNavigable(block.settings.action)),
      'content_columns' => section.blocks.isNotEmpty,
      'content_tabs' => _Tabs.panelsOf(section).isNotEmpty,
      'countdown' => section.endsAt != null,
      'social_links' => _Accounts.of(section).isNotEmpty,
      'quote' =>
        settings.string('words') != null && settings.string('name') != null,
      _ => true,
    };
  }

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      switch (section.type) {
        // It is a whole section or none at all, which only its own clock knows.
        'countdown' => _Countdown(section: section),
        _ => ThemeSectionShell(
            section: section,
            hasHeading:
                !const {'section_heading', 'quote'}.contains(section.type),
            hasParts: const {'button_group', 'content_columns', 'social_links'}
                .contains(section.type),
            child: switch (section.type) {
              'rich_text' => _RichText(section: section),
              'section_heading' => _SectionHeading(section: section),
              'button_group' => _Buttons(section: section),
              'content_columns' => _TextColumns(section: section),
              'content_tabs' => _Tabs(section: section),
              'social_links' => _Accounts(section: section),
              'quote' => _Saying(section: section),
              _ => _Line(section: section),
            },
          ),
      };
}

const EdgeInsets _besideWords =
    EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault);

class _RichText extends StatelessWidget {
  const _RichText({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final side = SectionSide.of(settings);
    final button = ThemeButton.of(context, settings, usual: 'read_more');
    final size = switch (settings.string('text_size')) {
      'small' => 15.0,
      'large' => 19.0,
      _ => 16.5,
    };
    final words = SizedBox(
      width: double.infinity,
      child: MerchantWords(settings.string('content')!,
          align: side.text, size: size),
    );
    final lines = settings.integer('fold_after', 0).clamp(0, 30);

    return Padding(
      padding: _besideWords,
      child: Column(crossAxisAlignment: side.cross, children: [
        if (lines == 0)
          words
        else
          FoldedWords(
            height: MediaQuery.textScalerOf(context).scale(size) *
                ThemeStyle.of(context).look.typography.lineHeight *
                lines,
            side: side.cross,
            child: words,
          ),
        if (button != null) ...[const SizedBox(height: 14), button],
      ]),
    );
  }
}

/// What somebody said, as the merchant wrote it down, and who that was.
/// What somebody said of the shop. Who said it stands in an arch, in the light of a stage, unless
/// the merchant chose a colour of their own for it.
class _Saying extends StatelessWidget {
  const _Saying({required this.section});

  final ThemeSectionSchema section;

  static const EdgeInsets _air =
      EdgeInsets.symmetric(horizontal: 22, vertical: 24);

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final edge = EdgeInsets.symmetric(horizontal: SectionEdge.of(context));
    final isWide = SectionEdge.of(context, 1) == 0;

    if (section.variant == 'plain') {
      return Padding(
          padding: _besideWords,
          child: _said(context, style.textPrimary, style.accent));
    }
    if (style.color(section.settings.string('band_color')) case final own?) {
      final ink = style.inkOn(own);
      return Padding(
        padding: edge,
        child: Container(
          padding: _air,
          decoration: BoxDecoration(
              color: own,
              borderRadius:
                  isWide ? BorderRadius.zero : style.look.stageCorners),
          child: _said(context, ink, ink.withValues(alpha: .55), quiet: ink),
        ),
      );
    }

    final side = SectionSide.of(section.settings);
    return Padding(
      padding: edge,
      child: LavkooPane(
        kind: PaneKind.stage,
        padding: EdgeInsets.zero,
        outline:
            RoundOutline(isWide ? BorderRadius.zero : style.look.stageCorners),
        child: SectionNight(
          child: Stack(children: [
            Positioned.fill(
              child: LavkooStageLight(
                light: StageLight(
                    at: switch (side) {
                      SectionSide.start => .18,
                      SectionSide.center => .5,
                      SectionSide.end => .82,
                    },
                    floor: .42,
                    spread: .5),
              ),
            ),
            Padding(
              padding: _air,
              child: Builder(builder: (context) {
                final look = LavkooLook.of(context);
                return _said(
                    context, look.palette.text, look.garden.sandBright);
              }),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _said(BuildContext context, Color ink, Color mark, {Color? quiet}) {
    final settings = section.settings;
    final side = SectionSide.of(settings);
    final hasPortrait = settings.string('image') != null;
    final isBeside = hasPortrait &&
        side != SectionSide.center &&
        MediaQuery.sizeOf(context).width >= 768;
    final portrait = LavkooNiche(
      width: isBeside ? 136 : 88,
      height: isBeside ? 168 : 108,
      child: ThemePicture(settings: settings),
    );
    final role = settings.string('role');
    Widget words(String text, double size, double height, FontWeight weight,
            Color color) =>
        Text(text,
            textDirection: directionOf(text),
            textAlign: side.linesIn(context),
            style: TextStyle(
                color: color,
                fontSize: size,
                height: height,
                fontWeight: weight));

    final saying = Column(crossAxisAlignment: side.cross, children: [
      if (hasPortrait && !isBeside) ...[portrait, const SizedBox(height: 14)],
      Icon(Icons.format_quote_rounded, size: 38, color: mark),
      words(
          settings.string('words')!,
          switch (settings.string('size')) {
            'small' => 17,
            'large' => 25,
            _ => 20.5,
          },
          1.6,
          FontWeight.w600,
          ink),
      const SizedBox(height: 16),
      words(settings.string('name')!, 16.5, 1.4, FontWeight.w800, ink),
      if (role != null)
        words(role, 14.5, 1.5, FontWeight.w400,
            quiet ?? LavkooLook.of(context).garden.secondInk),
    ]);

    return SizedBox(
      width: double.infinity,
      child: MergeSemantics(
        child: !isBeside
            ? saying
            : Row(children: [
                if (side == SectionSide.start) ...[
                  portrait,
                  const SizedBox(width: 32),
                ],
                Expanded(child: saying),
                if (side == SectionSide.end) ...[
                  const SizedBox(width: 32),
                  portrait,
                ],
              ]),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final side = SectionSide.of(settings);
    final size = switch (settings.string('size')) {
      'medium' => 21.0,
      'display' => 35.0,
      _ => 27.0,
    };
    final link = ThemeButton.of(context, settings,
        usual: 'view_all', kind: ThemeButtonKind.quiet, fontSize: 14);

    return Padding(
      padding: _besideWords,
      child: SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: side.cross, children: [
          if (section.eyebrow case final eyebrow?)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(eyebrow,
                  textDirection: directionOf(eyebrow),
                  textAlign: side.linesIn(context),
                  style: TextStyle(
                      color: style.mutedText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          if (section.title case final title?)
            Semantics(
              header: true,
              child: Text(title,
                  textDirection: directionOf(title),
                  textAlign: side.linesIn(context),
                  style: TextStyle(
                      color: style.textPrimary,
                      fontSize: size,
                      height: 1.25,
                      fontWeight: style.look.typography.headingWeight)),
            ),
          if (settings.string('ornament') case 'line' || 'dot')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                key: const ValueKey('ornament'),
                width: settings.string('ornament') == 'dot' ? 9 : 64,
                height: settings.string('ornament') == 'dot' ? 9 : 3,
                decoration: BoxDecoration(
                    color: style.accent,
                    borderRadius: BorderRadius.circular(9)),
              ),
            ),
          if (section.subtitle case final subtitle?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(subtitle,
                  textDirection: directionOf(subtitle),
                  textAlign: side.linesIn(context),
                  style: TextStyle(
                      color: style.mutedText,
                      fontSize: 16,
                      height: style.look.typography.lineHeight)),
            ),
          if (link != null) link,
        ]),
      ),
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final side = SectionSide.of(settings);
    final gap = settings.integer('gap', 20).clamp(0, 80).toDouble();
    final (height, letters) = switch (settings.string('size')) {
      'small' => (44.0, 14.0),
      'large' => (58.0, 17.0),
      _ => (48.0, 15.0),
    };
    final buttons = [
      for (final block in section.blocks)
        if (ThemeButton.of(
          context,
          block.settings,
          labelKey: 'title',
          usual: 'read_more',
          height: height,
          fontSize: letters,
          isWide: settings.string('arrangement') == 'fill',
          kind: switch (block.settings.string('style')) {
            'outline' => ThemeButtonKind.outline,
            'quiet' => ThemeButtonKind.quiet,
            'underlined' => ThemeButtonKind.underlined,
            _ => ThemeButtonKind.primary,
          },
        )
            case final button?)
          button,
    ];
    if (settings.string('arrangement') == 'swipe') {
      return Align(
        alignment: side.place,
        heightFactor: 1,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: _besideWords,
          child: Row(children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) SizedBox(width: gap),
              SectionPart(index: index, child: button),
            ],
          ]),
        ),
      );
    }
    final parts = [
      for (final (index, button) in buttons.indexed)
        SectionPart(index: index, child: button),
    ];

    return Padding(
      padding: _besideWords,
      child: switch (settings.string('arrangement')) {
        'stack' => SizedBox(
            width: double.infinity,
            child: Column(crossAxisAlignment: side.cross, children: [
              for (final (index, part) in parts.indexed) ...[
                if (index > 0) SizedBox(height: gap),
                part,
              ],
            ]),
          ),
        // Each takes its share of the row, and a whole row where there are more than two.
        'fill' => SectionColumns(
            columns: buttons.length == 2 ? 2 : 1, gap: gap, children: buttons),
        _ => SizedBox(
            width: double.infinity,
            child: Wrap(
                alignment: side.wrap,
                spacing: gap,
                runSpacing: gap,
                children: parts),
          ),
      },
    );
  }
}

/// A line between two things of a page.
class _Line extends StatelessWidget {
  const _Line({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;

    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: Align(
          alignment: SectionSide.of(settings).place,
          heightFactor: 1,
          child: FractionallySizedBox(
            widthFactor: settings.integer('length', 100).clamp(5, 100) / 100,
            child: CustomPaint(
              painter: _LinePainter(
                kind: settings.string('style') ?? 'line',
                thickness:
                    settings.integer('thickness', 1).clamp(1, 20).toDouble(),
                color: switch (settings.string('tone')) {
                  'accent' => style.accent,
                  'text' => style.textPrimary,
                  _ => style.border,
                },
              ),
              child: SizedBox(
                width: double.infinity,
                height: settings.string('style') == 'ornament'
                    ? 22
                    : settings.integer('thickness', 1).clamp(1, 20).toDouble(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(
      {required this.kind, required this.thickness, required this.color});

  final String kind;
  final double thickness;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final pen = Paint()
      ..color = color
      ..strokeWidth = thickness;
    void line(double from, double to) =>
        canvas.drawLine(Offset(from, middle), Offset(to, middle), pen);

    switch (kind) {
      case 'dashed':
        final dash = thickness * 3 + 4;
        for (var at = 0.0; at < size.width; at += dash * 2) {
          line(at, (at + dash).clamp(0, size.width));
        }
      case 'dots':
        for (var at = thickness; at < size.width; at += thickness * 2 + 4) {
          canvas.drawCircle(Offset(at, middle), thickness / 2, pen);
        }
      case 'ornament':
        final centre = size.width / 2;
        line(0, centre - 18);
        line(centre + 18, size.width);
        canvas.drawCircle(Offset(centre, middle), 5, pen);
      default:
        line(0, size.width);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.kind != kind || old.thickness != thickness || old.color != color;
}

/// Words side by side, each with a picture above it and a link under it where it has them.
class _TextColumns extends StatelessWidget {
  const _TextColumns({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final columns = settings.forScreen(context, 'columns')?.clamp(1, 4) ??
        (MediaQuery.sizeOf(context).width < 600
            ? 1
            : settings.integer('columns', 3).clamp(1, 3));
    final vertical = settings.string('vertical');
    if (settings.string('arrangement') == 'rail') {
      return SectionRail(
        inView: columns,
        gap: settings.integer('gap', 20).clamp(0, 80).toDouble(),
        children: [
          for (final block in section.blocks)
            _TextColumn(
                section: section, column: block.settings, isLevel: true),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionColumns(
        columns: columns,
        gap: settings.integer('gap', 20).clamp(0, 80).toDouble(),
        alignment: vertical == 'middle'
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        isLevel: vertical == 'stretch' && columns > 1,
        children: [
          for (final block in section.blocks)
            _TextColumn(section: section, column: block.settings),
        ],
      ),
    );
  }
}

class _TextColumn extends StatelessWidget {
  const _TextColumn(
      {required this.section, required this.column, this.isLevel = false});

  final ThemeSectionSchema section;
  final ThemeSettings column;

  /// Whether it is given the height of its neighbours, so that its link can stand at its foot.
  final bool isLevel;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final side = SectionSide.of(section.settings);
    final title = column.string('title');
    final body = column.string('body');
    // A colour of its own makes a card of it, whatever the others are.
    final ground = style.color(column.string('background'));
    final ink = ground == null ? null : style.inkOn(ground);
    final link = ThemeButton.of(context, column,
        usual: 'read_more', kind: ThemeButtonKind.quiet, color: ink);

    // In a card it reaches the card's own edges.
    final isCard = section.variant == 'card' || ground != null;
    final picture = column.string('image') == null
        ? null
        : Padding(
            padding: EdgeInsets.only(bottom: isCard ? 0 : 16),
            child: ClipRRect(
              borderRadius: isCard ? BorderRadius.zero : look.innerCorners,
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child:
                    ThemePicture(settings: column, section: section.settings),
              ),
            ),
          );

    final standsAtFoot = isLevel && ground != null;
    final words = Column(
      crossAxisAlignment: side.cross,
      children: [
        if (picture != null && !isCard) picture,
        if (title != null)
          Text(title,
              textDirection: directionOf(title),
              textAlign: side.linesIn(context),
              style: TextStyle(
                  color: ink ?? style.textPrimary,
                  fontSize: 19,
                  height: 1.3,
                  fontWeight: look.typography.headingWeight)),
        if (body != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(body,
                textDirection: directionOf(body),
                textAlign: side.linesIn(context),
                style: TextStyle(
                    color: ink ?? style.mutedText,
                    fontSize: 16,
                    height: look.typography.lineHeight)),
          ),
        if (link != null) ...[if (standsAtFoot) const Spacer(), link],
      ],
    );

    final inside = Padding(padding: const EdgeInsets.all(20), child: words);

    return switch (isCard ? 'card' : section.variant) {
      'card' => Container(
          width: double.infinity,
          decoration: ground == null
              ? PaneDecoration.of(look)
              : BoxDecoration(color: ground, borderRadius: look.cardCorners),
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (picture != null)
              LavkooGoingOver(
                  into: ground ?? look.palette.surface, child: picture),
            standsAtFoot ? Expanded(child: inside) : inside,
          ]),
        ),
      'line' => Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(
              border: Border(top: BorderSide(color: style.accent, width: 2))),
          child: words,
        ),
      _ => SizedBox(width: double.infinity, child: words),
    };
  }
}

/// Words behind names, one of them open at a time.
class _Tabs extends StatefulWidget {
  const _Tabs({required this.section});

  final ThemeSectionSchema section;

  static List<ThemeSettings> panelsOf(ThemeSectionSchema section) => [
        for (final block in section.blocks)
          if (block.settings.string('title') != null) block.settings,
      ];

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  int _open = 0;

  @override
  Widget build(BuildContext context) {
    final panels = _Tabs.panelsOf(widget.section);
    final open = _open.clamp(0, panels.length - 1);
    final isAtSide = widget.section.variant == 'side' &&
        MediaQuery.sizeOf(context).width >= 768;
    final names = [
      for (var index = 0; index < panels.length; index++)
        _name(context, panels[index].string('title')!, index, index == open,
            isAtSide: isAtSide),
    ];
    final words = panels[open].string('content');
    final panel = Padding(
      padding: isAtSide
          ? const EdgeInsetsDirectional.only(
              end: Dimensions.paddingSizeDefault, top: 8)
          : _besideWords.copyWith(top: 14),
      child: words == null
          ? const SizedBox(width: double.infinity)
          : MerchantWords(words, key: ValueKey(open), size: 15.5),
    );

    if (isAtSide) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 240,
          child: Padding(
            padding: _besideWords,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: names),
          ),
        ),
        Expanded(child: panel),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: _besideWords,
        child: Row(children: names),
      ),
      panel,
    ]);
  }

  Widget _name(BuildContext context, String name, int index, bool isOpen,
      {required bool isAtSide}) {
    final style = ThemeStyle.of(context);
    final isFilled = widget.section.variant == 'pills' || isAtSide;
    final ink = !isOpen
        ? style.mutedText
        : isFilled
            ? style.look.palette.onPrimary
            : style.primary;

    return Semantics(
      selected: isOpen,
      button: true,
      child: Padding(
        padding: isFilled
            ? const EdgeInsetsDirectional.only(end: 8, bottom: 4)
            : EdgeInsets.zero,
        child: Material(
          color: !isFilled
              ? Colors.transparent
              : isOpen
                  ? style.primary
                  : style.surface,
          shape: isFilled
              ? StadiumBorder(
                  side:
                      BorderSide(color: isOpen ? style.primary : style.border))
              : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _open = index),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: isAtSide ? AlignmentDirectional.centerStart : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: isFilled
                  ? null
                  : BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: isOpen ? style.primary : style.border,
                              width: isOpen ? 3 : 1))),
              child: Text(name,
                  style: TextStyle(
                      color: ink,
                      fontSize: 15,
                      fontWeight: isOpen ? FontWeight.w700 : FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The time left until a moment the merchant chose.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.section});

  final ThemeSectionSchema section;

  static const double _air = 20;

  @override
  Widget build(BuildContext context) => TimeLeft(
        until: section.endsAt,
        isCounting: true,
        builder: (context, left) => _drawn(context, left!),
      );

  Widget _drawn(BuildContext context, Duration left) {
    if (left <= Duration.zero &&
        section.settings.string('when_over') != 'message') {
      return const SizedBox.shrink();
    }

    return ThemeSectionShell(
      section: section,
      hasHeading: false,
      child: Builder(
        builder: (context) => Padding(
          padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
          child: SizedBox(
            width: double.infinity,
            child: switch (section.variant) {
              'card' => LavkooPane(
                  padding: const EdgeInsets.all(_air),
                  child: _inTheMiddle(context, left)),
              'plain' => _inTheMiddle(context, left),
              _ => SceneStage(
                  scene: LavkooScene.hourglass,
                  words: (context) => _words(context, TextAlign.start),
                  below: (context) => [
                    const SizedBox(height: 14),
                    _time(context, left,
                        ink: LavkooLook.of(context).garden.sandBright),
                    if (_button(context) case final button?) ...[
                      const SizedBox(height: 18),
                      button,
                    ],
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }

  Widget _inTheMiddle(BuildContext context, Duration left) => Column(children: [
        ..._words(context, TextAlign.center),
        const SizedBox(height: 14),
        _time(context, left, ink: LavkooLook.of(context).palette.text),
        if (_button(context) case final button?)
          Padding(padding: const EdgeInsets.only(top: 16), child: button),
      ]);

  List<Widget> _words(BuildContext context, TextAlign align) {
    final look = LavkooLook.of(context);
    Widget words(String text, double size, Color color, FontWeight weight) =>
        Text(text,
            textAlign: align,
            textDirection: directionOf(text),
            style: TextStyle(
                color: color,
                fontSize: size,
                height: 1.35,
                fontWeight: weight));

    return [
      if (section.eyebrow case final eyebrow?)
        words(eyebrow, 14, look.garden.sandText, FontWeight.w700),
      if (section.title case final title?)
        words(title, 24, look.palette.text, look.typography.headingWeight),
      if (section.subtitle case final subtitle?)
        words(subtitle, 15, look.garden.secondInk, FontWeight.w400),
    ];
  }

  Widget _time(BuildContext context, Duration left, {required Color ink}) {
    final look = LavkooLook.of(context);

    return left <= Duration.zero
        ? Text(
            section.settings.string('over_text') ??
                getTranslated('the_time_is_over', context) ??
                '',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: ink,
                fontSize: 18,
                height: 1.35,
                fontWeight: FontWeight.w700))
        : ThemeClock(
            left: left,
            ink: ink,
            quiet: look.garden.secondInk,
            hasSeconds: section.settings.flag('show_seconds', true),
          );
  }

  Widget? _button(BuildContext context) =>
      ThemeButton.of(context, section.settings, usual: 'shop_now');
}

/// The shop's pages on other sites.
class _Accounts extends StatelessWidget {
  const _Accounts({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  static List<ThemeSettings> of(ThemeSectionSchema section) => [
        for (final account in section.settings.parts('accounts'))
          if (account.string('name') != null &&
              Uri.tryParse(account.string('link') ?? '')?.host.isNotEmpty ==
                  true)
            account,
      ];

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final (height, letters) = switch (settings.string('size')) {
      'small' => (44.0, 13.0),
      'large' => (64.0, 17.0),
      _ => (50.0, 15.0),
    };
    final kind = section.variant ?? 'icons';

    return Padding(
      padding: _besideWords,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: SectionSide.of(settings).wrap,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (index, account) in of(section).indexed)
              SectionPart(
                index: index,
                child: Semantics(
                  link: true,
                  label: account.string('name'),
                  excludeSemantics: true,
                  onTap: () => _open(context, account),
                  child: Material(
                    color: style.surface,
                    shape: StadiumBorder(side: BorderSide(color: style.border)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _open(context, account),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: height, minWidth: height),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: kind == 'icons' ? 0 : 18),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (kind != 'names')
                                _AccountMark(
                                    name: account.string('name')!,
                                    size: height * .44),
                              if (kind == 'both') const SizedBox(width: 8),
                              if (kind != 'icons')
                                Text(_called(account.string('name')!),
                                    style: TextStyle(
                                        color: style.textPrimary,
                                        fontSize: letters,
                                        fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static void _open(BuildContext context, ThemeSettings account) => _actions.go(
      context, ThemeAction(type: 'url', url: account.string('link')));

  static String _called(String name) => name
      .split(RegExp('[-_ ]+'))
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

/// The mark a site is known by, or the first letter of its name.
class _AccountMark extends StatelessWidget {
  const _AccountMark({required this.name, required this.size});

  final String name;
  final double size;

  static const Map<String, IconData> _known = {
    'facebook': Icons.facebook,
    'tiktok': Icons.tiktok,
    'telegram': Icons.telegram,
    'snapchat': Icons.snapchat,
    'whatsapp': Icons.chat_outlined,
  };

  static const String _camera =
      '<rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4.2"/>'
      '<circle cx="17.2" cy="6.8" r=".6"/>';
  static const Map<String, String> _drawn = {
    'instagram': _camera,
    'youtube':
        '<rect x="2" y="5" width="20" height="14" rx="4"/><path d="M10 9l5 3-5 3z"/>',
    'twitter': '<path d="M4 4l16 16M20 4L4 20"/>',
    'x': '<path d="M4 4l16 16M20 4L4 20"/>',
    'linkedin':
        '<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M7.5 10.5V17M7.5 7v.2M11.5 17v-6.5M11.5 13.5a2.6 2.6 0 0 1 5.2 0V17"/>',
  };

  @override
  Widget build(BuildContext context) {
    final color = ThemeStyle.of(context).primary;
    final site = name.toLowerCase().trim();
    if (_known[site] case final icon?) {
      return Icon(icon, size: size, color: color);
    }
    if (_drawn[site] case final lines?) {
      return SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
        'stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">$lines</svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
    }

    return Text(name.characters.first.toUpperCase(),
        style: TextStyle(
            color: color, fontSize: size * .8, fontWeight: FontWeight.w800));
  }
}
