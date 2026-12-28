import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// Two photographs of one thing in one window: what was before lies at the start, what came of it
/// at the end, and the lit line between them is drawn aside by hand.
class BeforeAfter extends StatefulWidget {
  const BeforeAfter({
    super.key,
    required this.before,
    required this.after,
    required this.corners,
    this.height,
  });

  final String before;
  final String after;
  final BorderRadius corners;

  /// The height the shop chose, or as high as it is wide.
  final double? height;

  @override
  State<BeforeAfter> createState() => _BeforeAfterState();
}

class _BeforeAfterState extends State<BeforeAfter> {
  /// How much of the window shows what was before.
  double _share = .5;
  bool _isInHand = false;

  static const double _handle = 44;
  static const double _step = .2;

  /// Below this a side is too narrow for its word.
  static const double _roomForAWord = .24;

  void _goTo(double share) => setState(() => _share = share.clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final isLeftFirst = Directionality.of(context) == TextDirection.ltr;
    final motion = LavkooMotion.of(context);
    final time = !_isInHand && motion.moves(MotionFeature.gallery)
        ? motion.time(MotionFeature.gallery)
        : Duration.zero;
    final before = getTranslated('before', context) ?? '';
    final after = getTranslated('after', context) ?? '';
    String told(double share) =>
        '$before ${(share.clamp(0, 1) * 100).round()}%';

    return Semantics(
      container: true,
      slider: true,
      label: '$before, $after',
      value: told(_share),
      increasedValue: told(_share + _step),
      decreasedValue: told(_share - _step),
      onIncrease: () => _goTo(_share + _step),
      onDecrease: () => _goTo(_share - _step),
      child: ExcludeSemantics(
        child: _inItsHeight(
          LayoutBuilder(builder: (context, window) {
            double shareAt(double x) =>
                (isLeftFirst ? x : window.maxWidth - x) / window.maxWidth;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (tap) {
                LavkooTouch.selection();
                _goTo(shareAt(tap.localPosition.dx));
              },
              onHorizontalDragStart: (_) => setState(() => _isInHand = true),
              onHorizontalDragUpdate: (drag) =>
                  _goTo(shareAt(drag.localPosition.dx)),
              onHorizontalDragEnd: (_) => setState(() => _isInHand = false),
              onHorizontalDragCancel: () => setState(() => _isInHand = false),
              child: LavkooWindow(
                outline: RoundOutline(widget.corners),
                child: LavkooFollow(
                  to: _share,
                  time: time,
                  builder: (context, at, _) => _opened(
                      context, at.clamp(0, 1), window.biggest, before, after),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _inItsHeight(Widget window) => switch (widget.height) {
        final height? => SizedBox(height: height, child: window),
        null => AspectRatio(aspectRatio: 1, child: window),
      };

  Widget _opened(BuildContext context, double at, Size window, String before,
      String after) {
    final look = LavkooLook.of(context);

    return Stack(fit: StackFit.expand, children: [
      _photo(widget.after),
      ClipRect(
        clipper: _StartOf(at, Directionality.of(context)),
        child: _photo(widget.before),
      ),
      PositionedDirectional(
        start: window.width * at - 1,
        top: 0,
        bottom: 0,
        width: 2,
        child: DecoratedBox(
            decoration: BoxDecoration(color: look.garden.sandBright)),
      ),
      PositionedDirectional(
        start: window.width * at - _handle / 2,
        top: window.height * .5 - _handle / 2,
        child: LavkooRoundPlate(
          size: _handle,
          isLit: true,
          child: Icon(Icons.compare_arrows_rounded,
              size: 22, color: look.garden.lampInk),
        ),
      ),
      for (final (word, isAtStart, room) in [
        (before, true, at),
        (after, false, 1 - at),
      ])
        PositionedDirectional(
          start: isAtStart ? 12 : null,
          end: isAtStart ? null : 12,
          bottom: 12,
          child: AnimatedOpacity(
            opacity: room > _roomForAWord ? 1 : 0,
            duration: LavkooMotion.of(context).distance > 0
                ? const Duration(milliseconds: 160)
                : Duration.zero,
            child: LavkooTag(word,
                color: const Color(0xD6041A12), ink: const Color(0xFFFFFDF7)),
          ),
        ),
    ]);
  }

  Widget _photo(String address) => CustomImageWidget(
      image: address,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity);
}

/// The part of a window from its start as far as [share] of its width.
class _StartOf extends CustomClipper<Rect> {
  const _StartOf(this.share, this.direction);

  final double share;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    final part = size.width * share;
    return direction == TextDirection.ltr
        ? Rect.fromLTWH(0, 0, part, size.height)
        : Rect.fromLTWH(size.width - part, 0, part, size.height);
  }

  @override
  bool shouldReclip(_StartOf old) =>
      old.share != share || old.direction != direction;
}
