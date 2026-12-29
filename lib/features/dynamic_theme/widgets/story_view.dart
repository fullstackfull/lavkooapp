import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_pulled_away.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_film.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The stories of a section over the whole screen, one after the other: the film or the picture of each to every edge, its words on the
/// dark at its foot, and its way on. A touch at the side or a stroke across goes to the next, a pull downwards puts them away.
class StoryView extends StatefulWidget {
  const StoryView({super.key, required this.stories, this.first = 0});

  final List<ThemeSettings> stories;
  final int first;

  /// Whether a [story] is opened and looked at: one that is only a picture with a link leads there at once.
  static bool opens(ThemeSettings story) =>
      story.string('button_text') != null ||
      ThemeFilm.addressOf(story.string('video')) != null;

  /// Opens them out of the one that was touched, which [context] is of.
  static void open(
      BuildContext context, List<ThemeSettings> stories, int first) {
    // Read where the section stands: the page above it does not have its look.
    final theme = LavkooNight.themeOf(context);
    final motion = LavkooMotion.of(context);
    final box = context.findRenderObject()! as RenderBox;
    final from =
        box.localToGlobal(box.size.topCenter(Offset(0, box.size.width / 2)));

    showGeneralDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: motion.time(MotionFeature.gallery, 1.1),
      pageBuilder: (_, __, ___) =>
          Theme(data: theme, child: StoryView(stories: stories, first: first)),
      transitionBuilder: (_, come, __, page) => ClipPath(
        clipper: _OutOfTheMedal(
            from,
            motion.moves(MotionFeature.gallery)
                ? CurvedAnimation(parent: come, curve: Curves.easeInOutCubic)
                : const AlwaysStoppedAnimation(1)),
        child: page,
      ),
    );
  }

  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> {
  late final PageController _pages = PageController(initialPage: widget.first);
  late int _at = widget.first;

  /// The part of the width at which a touch goes back.
  static const double _back = .3;

  void _leave() => Navigator.of(context).pop();

  void _go(int to) {
    if (to < 0) return;
    if (to >= widget.stories.length) return _leave();
    final motion = LavkooMotion.of(context);
    if (motion.moves(MotionFeature.gallery)) {
      _pages.animateToPage(to,
          duration: motion.time(MotionFeature.gallery), curve: motion.curve);
    } else {
      _pages.jumpToPage(to);
    }
  }

  void _touch(TapUpDetails hand, double width) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final along = hand.localPosition.dx / width;
    _go((isRtl ? 1 - along : along) < _back ? _at - 1 : _at + 1);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final stories = widget.stories;
    final top = MediaQuery.paddingOf(context).top;
    final hasOthers = stories.length > 1;
    final bar = top + (hasOthers ? _Beads.height : 0);

    return LavkooPulledAway(
      onGone: _leave,
      child: LavkooToTheEdge(
        color: look.palette.background,
        child: Material(
          color: look.palette.background,
          child: Stack(fit: StackFit.expand, children: [
            LayoutBuilder(
              builder: (context, box) => Semantics(
                value: hasOthers ? _place(_at) : null,
                increasedValue:
                    _at + 1 < stories.length ? _place(_at + 1) : null,
                decreasedValue: _at > 0 ? _place(_at - 1) : null,
                onIncrease:
                    _at + 1 < stories.length ? () => _go(_at + 1) : null,
                onDecrease: _at > 0 ? () => _go(_at - 1) : null,
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onTapUp: (hand) => _touch(hand, box.maxWidth),
                  child: PageView.builder(
                    controller: _pages,
                    onPageChanged: (at) => setState(() => _at = at),
                    itemCount: stories.length,
                    itemBuilder: (context, at) => _Story(stories[at],
                        isShown: at == _at, under: bar, onLeave: _leave),
                  ),
                ),
              ),
            ),
            if (hasOthers)
              Positioned(
                top: top + 8,
                left: 14,
                right: 14,
                child: ExcludeSemantics(
                    child: _Beads(count: stories.length, at: _at)),
              ),
            PositionedDirectional(
              top: bar + 10,
              start: 10,
              child: LavkooRoundGlass(
                  icon: Icons.close_rounded,
                  label: getTranslated('close', context) ?? '',
                  onTap: _leave),
            ),
          ]),
        ),
      ),
    );
  }

  String _place(int at) => '${at + 1} / ${widget.stories.length}';
}

class _Story extends StatelessWidget {
  const _Story(this.story,
      {required this.isShown, required this.under, required this.onLeave});

  final ThemeSettings story;

  /// Whether it is the one that is looked at: only its film runs.
  final bool isShown;

  /// What lies over its head.
  final double under;
  final VoidCallback onLeave;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final video = story.string('video');
    final title = story.string('title');
    final night = look.palette.background;
    final still = ThemePicture(settings: story);

    return Stack(fit: StackFit.expand, children: [
      // A film is asked for by whoever opened it, and begins at once.
      isShown && ThemeFilm.addressOf(video) != null
          ? ThemeFilm(
              video: video!, still: still, fit: BoxFit.contain, under: under)
          : still,
      _Dusk(from: Alignment.bottomCenter, night: night, share: .42),
      _Dusk(from: Alignment.topCenter, night: night, share: .16),
      SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null)
                    Text(title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(title),
                        textAlign: beginningOf(context),
                        style: tajawalBlack.copyWith(
                            fontSize: 30,
                            height: 1.25,
                            color: look.palette.text)),
                  if (_actions.isNavigable(story.action)) ...[
                    const SizedBox(height: 18),
                    LavkooButton(
                      look: look,
                      label: story.string('button_text') ??
                          getTranslated('shop_now', context) ??
                          '',
                      onTap: () {
                        onLeave();
                        _actions.go(context, story.action);
                      },
                    ),
                  ],
                ]),
          ),
        ),
      ),
    ]);
  }
}

/// The dark that comes over the picture from one of its edges, for what stands there to be read.
class _Dusk extends StatelessWidget {
  const _Dusk({required this.from, required this.night, required this.share});

  final Alignment from;
  final Color night;

  /// Of the height of the screen.
  final double share;

  @override
  Widget build(BuildContext context) => Align(
        alignment: from,
        child: IgnorePointer(
          child: Container(
            width: double.infinity,
            height: MediaQuery.sizeOf(context).height * share,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: from,
                end: -from,
                colors: [
                  night.withValues(alpha: from.y > 0 ? 1 : .8),
                  night.withValues(alpha: from.y > 0 ? .82 : .5),
                  night.withValues(alpha: 0),
                ],
                stops: const [0, .55, 1],
              ),
            ),
          ),
        ),
      );
}

/// How many stories there are, and which of them this is.
class _Beads extends StatelessWidget {
  const _Beads({required this.count, required this.at});

  final int count;
  final int at;

  static const double height = 12;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Row(children: [
      for (var one = 0; one < count; one++)
        Expanded(
          child: AnimatedContainer(
            duration: LavkooMotion.of(context).time(MotionFeature.gallery, .6),
            height: 4,
            margin: EdgeInsetsDirectional.only(start: one > 0 ? 5 : 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: one <= at
                  ? look.garden.sandBright
                  : look.palette.text.withValues(alpha: .34),
            ),
          ),
        ),
    ]);
  }
}

/// The screen as it grows out of the round picture that was touched.
class _OutOfTheMedal extends CustomClipper<Path> {
  _OutOfTheMedal(this.from, this.come) : super(reclip: come);

  final Offset from;
  final Animation<double> come;

  @override
  Path getClip(Size size) {
    if (come.value >= 1) return Path()..addRect(Offset.zero & size);
    final far = math.max(from.dx, size.width - from.dx);
    final deep = math.max(from.dy, size.height - from.dy);

    return Path()
      ..addOval(Rect.fromCircle(
          center: from,
          radius: math.sqrt(far * far + deep * deep) * come.value));
  }

  @override
  bool shouldReclip(_OutOfTheMedal old) => old.from != from || old.come != come;
}
