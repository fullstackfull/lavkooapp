import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// What answers a finger: the thing under it gives a little and light falls on it, quickly in and
/// slowly out. A press on a button that lies inside is the button's alone.
///
/// Where nothing may move only the light answers.
class LavkooPress extends StatefulWidget {
  const LavkooPress({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.outline,
    this.label,
    this.isSelected,
    this.gives = .975,
  });

  final Widget child;

  /// Null leaves the thing as it is, without an answer.
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Where the light falls; the theme's card where nothing is said.
  final PaneOutline? outline;

  /// What a screen reader calls it, in place of the words inside.
  final String? label;
  final bool? isSelected;

  /// How small it becomes under the finger.
  final double gives;

  /// Light comes quickly and goes slowly.
  static const Duration lightIn = Duration(milliseconds: 160);
  static const Duration lightOut = Duration(milliseconds: 420);

  @override
  State<LavkooPress> createState() => _LavkooPressState();
}

class _LavkooPressState extends State<LavkooPress> {
  bool _isDown = false;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final outline = widget.outline ?? RoundOutline(look.cardCorners);
    final mayMove = LavkooMotion.of(context).distance > 0;
    final time = _isDown ? LavkooPress.lightIn : LavkooPress.lightOut;

    return Semantics(
      button: widget.onTap != null,
      selected: widget.isSelected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label == null ? null : widget.onTap,
      child: AnimatedScale(
        scale: _isDown && mayMove ? widget.gives : 1,
        duration: time,
        curve: Curves.easeOutCubic,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: _OutlineBorder(outline),
            highlightColor: Colors.transparent,
            splashColor: Colors.transparent,
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHighlightChanged: (isDown) => setState(() => _isDown = isDown),
            child: Stack(fit: StackFit.passthrough, children: [
              widget.child,
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _isDown ? 1 : 0,
                    duration: time,
                    child: ClipPath(
                      clipper:
                          OutlineClipper(outline, Directionality.of(context)),
                      child: ColoredBox(
                          color: look.isDark
                              ? const Color(0x1FFCE4BA)
                              : const Color(0x59FFFFFF)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _OutlineBorder extends ShapeBorder {
  const _OutlineBorder(this.outline);

  final PaneOutline outline;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      outline.pathOf(rect, textDirection ?? TextDirection.ltr);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
