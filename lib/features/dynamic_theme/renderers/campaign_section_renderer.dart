import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/running_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The sections a shop speaks loudest with: one campaign that fills the screen, a strip that floats
/// over the page, and short messages that run across it.
class CampaignSectionRenderer extends SectionRenderer {
  const CampaignSectionRenderer();

  @override
  List<String> get types =>
      const ['campaign_takeover', 'floating_strip', 'ticker'];

  @override
  bool canRender(ThemeSectionSchema section) => switch (section.type) {
        'floating_strip' => section.settings.string('text') != null,
        'ticker' => _Ticker.messagesOf(section).isNotEmpty,
        _ => section.title != null || section.settings.string('image') != null,
      };

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      switch (section.type) {
        'floating_strip' =>
          _FloatingStrip(key: ValueKey(section.uuid), section: section),
        'ticker' => ThemeSectionShell(
            section: section,
            hasHeading: false,
            child: Builder(
              builder: (context) => Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
                child: WhileInSight(builder: (_) => _Ticker(section: section)),
              ),
            ),
          ),
        _ => _Takeover(section: section),
      };
}

/// Whether there is room for a picture and its words side by side.
bool _isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 600;

/// One campaign with its picture, its words, its clock and its two ways in.
class _Takeover extends StatelessWidget {
  const _Takeover({required this.section});

  final ThemeSectionSchema section;

  /// A phone's screen is never filled altogether, so that the page is seen to go on.
  static const double _mostOfAPhone = .82;

  @override
  Widget build(BuildContext context) => TimeLeft(
        until: section.endsAt,
        builder: (context, left) {
          final isOver = left != null && left <= Duration.zero;
          if (isOver && section.settings.string('when_over') != 'keep') {
            return const SizedBox.shrink();
          }

          return ThemeSectionShell(
            section: section,
            hasHeading: false,
            child: Builder(builder: (context) => _drawn(context, isOver)),
          );
        },
      );

  Widget _drawn(BuildContext context, bool isOver) {
    final look = ThemeStyle.of(context).look;
    final settings = section.settings;
    final edge = SectionEdge.of(context);
    final isWide = _isWide(context);
    final share = settings.integer('screen_share', 86).clamp(50, 100) / 100;
    final height = math.max(
        400.0,
        MediaQuery.sizeOf(context).height *
            (isWide ? share : math.min(share, _mostOfAPhone)));
    final words =
        _Words.areIn(section) ? _Words(section: section, isOver: isOver) : null;

    final depth = section.variant == 'open'
        ? .12
        : settings.integer('overlay', 20).clamp(0, 90).toDouble() / 100;
    final picture = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            LavkooEmergingPicture.night.withValues(alpha: depth),
            LavkooEmergingPicture.night.withValues(alpha: depth * .25),
          ],
        ),
      ),
      child: ThemePicture(settings: settings),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: ClipRRect(
        borderRadius:
            BorderRadius.circular(edge == 0 ? 0 : look.glass.radius * 1.15),
        child: words == null
            ? SizedBox(height: height, width: double.infinity, child: picture)
            : switch (section.variant) {
                'panel' => _panel(context, picture, words, height),
                'open' => _emerging(
                    context, picture, height, SectionNight(child: words),
                    overlap: 34),
                _ => _emerging(context, picture, height, _onGlass(words),
                    overlap: 150),
              },
      ),
    );
  }

  /// The picture goes out into the night under the words, which stand [overlap] high on it, so that
  /// what it is of is seen above them.
  Widget _emerging(
      BuildContext context, Widget picture, double height, Widget words,
      {required double overlap}) {
    final isWide = _isWide(context);

    return LavkooEmergingPicture(
      height: height,
      ground: LavkooEmergingPicture.night,
      under: overlap,
      fades: math.max(132, overlap),
      picture: picture,
      words: Align(
        alignment: switch (section.settings.string('place')) {
          'center' => Alignment.bottomCenter,
          'end' => AlignmentDirectional.bottomEnd,
          _ => AlignmentDirectional.bottomStart,
        },
        heightFactor: 1,
        child: Padding(
          padding: EdgeInsets.all(isWide ? 32 : 12),
          child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxWidth: isWide ? 560 : double.infinity),
              child: words),
        ),
      ),
    );
  }

  /// The pane is of the night its picture goes out into, unless the merchant chose a light for the
  /// section.
  Widget _onGlass(Widget words) {
    final pane = Builder(builder: (context) {
      final look = LavkooLook.of(context);
      return LavkooGlass(
        look: look,
        place: GlassPlace.hero,
        corners: look.innerCorners,
        child: Padding(padding: const EdgeInsets.all(22), child: words),
      );
    });

    return switch (section.settings.string('section_scheme')) {
      'light' || 'brand' => pane,
      _ => SectionNight(child: pane),
    };
  }

  /// The words on a ground of their own, under the picture or beside it.
  Widget _panel(
      BuildContext context, Widget picture, Widget words, double height) {
    final ground = ColoredBox(
      color: ThemeStyle.of(context).surface,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(heightFactor: 1, child: words),
      ),
    );
    if (!_isWide(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: height * .6, child: picture),
        ground,
      ]);
    }

    // As high as the words need, and the picture beside them as high as they are.
    final isReversed = section.settings.string('place') == 'end';
    const beside = Expanded(child: SizedBox.shrink());
    final text = Expanded(
      child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height), child: ground),
    );
    final shown = Expanded(child: picture);
    return Stack(children: [
      Positioned.fill(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: isReversed ? [shown, beside] : [beside, shown],
        ),
      ),
      Row(children: isReversed ? [beside, text] : [text, beside]),
    ]);
  }
}

/// What a campaign says, the time it still has, and where it leads.
class _Words extends StatelessWidget {
  const _Words({required this.section, required this.isOver});

  final ThemeSectionSchema section;
  final bool isOver;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  static bool areIn(ThemeSectionSchema section) =>
      section.title != null ||
      section.subtitle != null ||
      _actions.isNavigable(section.settings.action);

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final palette = look.palette;
    final settings = section.settings;
    final isCentred = settings.string('place') == 'center';
    final button = ThemeButton.of(context, settings, usual: 'shop_now');
    final second = ThemeButton.second(context, settings, color: palette.text);

    Widget line(String text, double size, Color color, FontWeight weight,
            double height) =>
        Text(text,
            textAlign: isCentred ? TextAlign.center : null,
            textDirection: directionOf(text),
            style: TextStyle(
                color: color,
                fontSize: size,
                height: height,
                fontWeight: weight));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        // As wide as it may be, whatever its words are.
        const SizedBox(width: double.infinity),
        if (section.eyebrow case final eyebrow?)
          Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child:
                  line(eyebrow, 14, palette.mutedText, FontWeight.w500, 1.35)),
        if (section.title case final title?)
          LavkooHeadline(title,
              size: 32,
              maxLines: 3,
              textAlign: isCentred ? TextAlign.center : null),
        if (section.subtitle case final subtitle?)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: line(subtitle, 16, palette.mutedText, FontWeight.w400,
                  look.typography.lineHeight)),
        if (section.endsAt != null && !isOver)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: TimeLeft(
              until: section.endsAt,
              isCounting: true,
              builder: (context, left) => left! <= Duration.zero
                  ? const SizedBox.shrink()
                  : ThemeClock(
                      left: left, ink: palette.text, quiet: palette.mutedText),
            ),
          ),
        if (button != null || second != null)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (button != null) button,
                if (second != null) second
              ],
            ),
          ),
      ],
    );
  }
}

/// A short offer over the foot of the page. It comes after a while, and whoever closes it is left
/// alone for as long as its merchant chose.
class _FloatingStrip extends StatefulWidget {
  const _FloatingStrip({super.key, required this.section});

  final ThemeSectionSchema section;

  @override
  State<_FloatingStrip> createState() => _FloatingStripState();
}

class _FloatingStripState extends State<_FloatingStrip> {
  Timer? _comes;
  bool _isOpen = false;

  /// How far above the strip the page begins to go out.
  static const double _groundAbove = 16;

  ThemeSettings get _settings => widget.section.settings;
  bool get _hasPicture => _settings.string('image') != null;
  String get _closedUntil => 'strip_closed_until_${widget.section.uuid}';

  @override
  void initState() {
    super.initState();
    // Whoever looks at a draft wants to see it, closed before or not.
    if (context.read<DynamicThemeController>().isShowingADraft) {
      _isOpen = true;
    } else {
      _waitForItsTime();
    }
  }

  Future<void> _waitForItsTime() async {
    final kept = await SharedPreferences.getInstance();
    if (!mounted ||
        (kept.getInt(_closedUntil) ?? 0) >
            DateTime.now().millisecondsSinceEpoch) {
      return;
    }

    _comes = Timer(
      Duration(seconds: _settings.integer('after_seconds', 3).clamp(0, 60)),
      () {
        if (!mounted) return;
        setState(() => _isOpen = true);
        if (widget.section.countedAs case final entity?) {
          AnalyticsReporter.sectionSeen(entity,
              experiment: widget.section.experimentTag);
        }
      },
    );
  }

  Future<void> _close() async {
    setState(() => _isOpen = false);
    final days =
        Duration(days: _settings.integer('closed_for_days', 7).clamp(1, 60));
    final kept = await SharedPreferences.getInstance();
    await kept.setInt(
        _closedUntil, DateTime.now().add(days).millisecondsSinceEpoch);
  }

  @override
  void dispose() {
    _comes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOpen) return const SizedBox.shrink();
    final motion = LavkooMotion.of(context);

    return TimeLeft(
      until: widget.section.endsAt,
      builder: (context, left) => left != null && left <= Duration.zero
          ? const SizedBox.shrink()
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: motion.duration * 1.6,
              builder: (context, come, _) =>
                  _strip(context, come, isStill: motion.isReduced),
            ),
    );
  }

  /// It rises from beneath the foot of the screen, and once it stands its picture stands up in it.
  Widget _strip(BuildContext context, double come, {required bool isStill}) {
    final rises = LavkooSpring.soft.transform((come / .75).clamp(0, 1));
    final stands = LavkooSpring.tight.transform(((come - .4) / .6).clamp(0, 1));
    final look = ThemeStyle.of(context).look;
    final palette = look.palette;
    final corners = BorderRadius.circular(22);
    final isSolid = widget.section.variant == 'solid';
    final isLight = widget.section.variant == 'light';
    final held = Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
            _hasPicture ? 14 + _Standing.width + 10 : 16, 8, 4, 8),
        child: _held(context,
            ink: isSolid ? palette.onPrimary : palette.text,
            quiet: isSolid ? palette.onPrimary : palette.mutedText,
            isSolid: isSolid),
      ),
    );

    final strip = Align(
      heightFactor: 1,
      alignment: switch (_settings.string('place')) {
        'start' => AlignmentDirectional.centerStart,
        'end' => AlignmentDirectional.centerEnd,
        _ => Alignment.center,
      },
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: _isWide(context) ? 520 : double.infinity),
        child: Dismissible(
          key: ValueKey(widget.section.uuid),
          direction: DismissDirection.down,
          onDismissed: (_) => _close(),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: Stack(children: [
              Padding(
                padding:
                    EdgeInsets.only(top: _hasPicture ? _Standing.above : 0),
                child: isSolid || isLight
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: isSolid ? palette.primary : palette.surface,
                          borderRadius: corners,
                          border: isSolid
                              ? null
                              : Border.all(color: palette.border),
                          boxShadow: look.softShadow(1),
                        ),
                        child: held,
                      )
                    : LavkooGlass(
                        look: look,
                        place: GlassPlace.hero,
                        corners: corners,
                        child: held),
              ),
              if (_hasPicture)
                PositionedDirectional(
                  start: 14,
                  top: 0,
                  bottom: 12,
                  child: _Standing(
                      settings: _settings, stands: isStill ? 1 : stands),
                ),
            ]),
          ),
        ),
      ),
    );

    // What runs on beneath it goes out in the ground, down to the edge of the screen, and is not
    // read between the strip and the bar under it.
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: -FloatingStrips.air,
        right: -FloatingStrips.air,
        top: -_groundAbove,
        bottom: -(MediaQuery.paddingOf(context).bottom + FloatingStrips.air),
        child: Opacity(
          opacity: come,
          child: const RepaintBoundary(
            child: LavkooGroundPatch(
                isAtTheFoot: true, softEdge: _groundAbove * 1.8),
          ),
        ),
      ),
      Opacity(
        opacity: (come * 3).clamp(0, 1),
        child: FractionalTranslation(
            translation: Offset(0, isStill ? 0 : 1.4 * (1 - rises)),
            child: strip),
      ),
    ]);
  }

  Widget _held(BuildContext context,
      {required Color ink, required Color quiet, required bool isSolid}) {
    final palette = ThemeStyle.of(context).look.palette;
    final button = ThemeButton.of(context, _settings,
        usual: 'shop_now',
        fontSize: 14,
        color: isSolid ? palette.onPrimary : null,
        ink: isSolid ? palette.primary : null);
    final detail = _settings.string('detail');
    final text = _settings.string('text')!;
    final close = IconButton(
      onPressed: _close,
      tooltip: getTranslated('close', context),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(Icons.close_rounded, size: 20, color: ink),
    );

    return LayoutBuilder(
      builder: (context, room) {
        // The words are given the row before the button is, where both cannot be read in it.
        final isRoomy =
            room.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 330;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(text),
                        textAlign: beginningOf(context),
                        style: TextStyle(
                            color: ink,
                            fontSize: 14.5,
                            height: 1.35,
                            fontWeight: FontWeight.w700)),
                    if (detail != null)
                      Text(detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: directionOf(detail),
                          textAlign: beginningOf(context),
                          style: TextStyle(
                              color: quiet, fontSize: 13, height: 1.4)),
                  ],
                ),
              ),
              if (button != null && isRoomy) ...[
                const SizedBox(width: 8),
                button,
              ],
              close,
            ]),
            if (button != null && !isRoomy)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 6, end: 8),
                child: button,
              ),
          ],
        );
      },
    );
  }
}

/// The picture of the strip in an arch that looks over its upper edge. The words beside it say what it is of.
class _Standing extends StatelessWidget {
  const _Standing({required this.settings, required this.stands});

  final ThemeSettings settings;

  /// How far it has stood up, from 0 to 1.
  final double stands;

  static const double width = 52;
  static const double above = 22;
  static const _arch = BorderRadius.vertical(
      top: Radius.circular(width / 2), bottom: Radius.circular(12));

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform.scale(
          scale: .5 + .5 * stands,
          alignment: Alignment.bottomCenter,
          child: Opacity(
            opacity: stands.clamp(0, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: _arch,
                boxShadow: ThemeStyle.of(context).look.softShadow(1),
              ),
              child: ClipRRect(
                borderRadius: _arch,
                child: SizedBox(
                    width: width, child: ThemePicture(settings: settings)),
              ),
            ),
          ),
        ),
      );
}

/// Short messages, one after another, that run across the page without an end.
///
/// Somebody who asked for less movement, or who listens to the page, is given them once and in
/// their place, in a row that is swiped.
class _Ticker extends StatelessWidget {
  const _Ticker({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  /// As many as are run past in one round, as on the website: the speed is the same whether a
  /// merchant wrote one message or eight.
  static const int _inARound = 8;

  static List<ThemeSettings> messagesOf(ThemeSectionSchema section) => [
        for (final block in section.blocks)
          if (block.settings.string('text') != null) block.settings,
      ];

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final palette = look.palette;
    final settings = section.settings;
    final (size, air, weight) = switch (settings.string('size')) {
      'medium' => (19.0, 14.0, FontWeight.w600),
      'large' => (27.0, 20.0, look.typography.headingWeight),
      _ => (14.0, 10.0, FontWeight.w600),
    };
    final variant = section.variant;
    final isLight = variant == 'light';
    final isPlain = variant == 'plain';
    final style = TextStyle(
        color: isLight || isPlain ? palette.text : look.garden.lampInk,
        fontSize: size,
        height: 1.35,
        fontWeight: weight);
    final messages = messagesOf(section);
    final running = Padding(
      padding: EdgeInsets.symmetric(vertical: air),
      child: _EndsSoftly(
        by: isPlain ? 0 : _ribbon.cut,
        child: RunningStrip(
          time:
              Duration(seconds: settings.integer('seconds', 40).clamp(10, 120)),
          times: math.max(1, (_inARound / messages.length).ceil()),
          isReversed: settings.flag('reverse', false),
          label: messages.map((message) => message.string('text')).join('. '),
          children: [
            for (final message in messages)
              Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _one(context, message, style)),
          ],
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: isPlain
          ? running
          : DecoratedBox(
              decoration: isLight
                  ? PaneDecoration.of(look,
                      kind: PaneKind.solid, outline: _ribbon)
                  : PaneDecoration(
                      outline: _ribbon,
                      fill: look.buttonGradient,
                      edge: const Color(0x99FFFFFF),
                      line: const Color(0x00FFFFFF),
                      shade: lampShade(look),
                    ),
              child: running,
            ),
    );
  }

  static const _ribbon = RibbonOutline();

  List<Widget> _one(
      BuildContext context, ThemeSettings message, TextStyle style) {
    final text = message.string('text')!;
    final words =
        Text(text, maxLines: 1, textDirection: directionOf(text), style: style);

    return [
      _actions.isNavigable(message.action)
          ? InkWell(
              onTap: () => _actions.go(context, message.action), child: words)
          : words,
      _between(context, style.fontSize!),
    ];
  }

  /// What stands between two messages.
  Widget _between(BuildContext context, double size) {
    final mark = switch (section.settings.string('separator')) {
      'line' => SizedBox(width: 1, height: size),
      'star' => SizedBox.square(dimension: size * .85),
      'none' => const SizedBox(width: 5),
      _ => const SizedBox.square(dimension: 5),
    };
    final shape = switch (section.settings.string('separator')) {
      'line' => const RoundedRectangleBorder(),
      'star' => const StarBorder(points: 4, innerRadiusRatio: .28),
      'none' => null,
      _ => const CircleBorder(),
    };

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size * 1.5),
      child: shape == null
          ? mark
          : DecoratedBox(
              decoration: ShapeDecoration(
                  color: ThemeStyle.of(context).accent, shape: shape),
              child: mark),
    );
  }
}

/// Words that run past come out of the dark at one end and go back into it at the other, instead of
/// being cut off in the middle of a letter.
class _EndsSoftly extends StatelessWidget {
  const _EndsSoftly({required this.by, required this.child});

  /// How far from either end nothing is seen at all.
  final double by;
  final Widget child;

  static const double _softness = 26;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (box) {
          final gone = (by / box.width).clamp(0.0, .5);
          final whole = ((by + _softness) / box.width).clamp(0.0, .5);
          return LinearGradient(
            colors: const [
              Color(0x00FFFFFF),
              Color(0xFFFFFFFF),
              Color(0xFFFFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: [gone, whole, 1 - whole, 1 - gone],
          ).createShader(box);
        },
        child: child,
      );
}
