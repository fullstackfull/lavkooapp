import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Lets a customer stop what goes on by itself, with a button its theme may ask for.
///
/// What is drawn in here asks [HeldByHand.of] before it moves on its own. A swipe is the
/// customer's own movement and is never held.
class HeldByHand extends StatefulWidget {
  const HeldByHand({
    super.key,
    required this.goesOnByItself,
    required this.builder,
    this.isUnder = false,
  });

  /// Whether anything in here moves by itself at all; without it there is nothing to stop.
  final bool goesOnByItself;
  final WidgetBuilder builder;

  /// Whether the button stands under what moves, and not on a corner of its picture.
  final bool isUnder;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Held>()?.isHeld ?? false;

  @override
  State<HeldByHand> createState() => _HeldByHandState();
}

class _HeldByHandState extends State<HeldByHand> {
  bool _isHeld = false;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final hasButton = widget.goesOnByItself &&
        motion.allowsAutoplay &&
        motion.allows(MotionFeature.pauseButton);
    final body =
        _Held(isHeld: _isHeld, child: Builder(builder: widget.builder));
    if (!hasButton) return body;

    final button = _Button(
      isHeld: _isHeld,
      isOnPicture: !widget.isUnder,
      onTap: () => setState(() => _isHeld = !_isHeld),
    );
    return widget.isUnder
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              body,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 6, end: 12),
                  child: button,
                ),
              ),
            ],
          )
        : Stack(
            children: [
              body,
              PositionedDirectional(top: 10, end: 20, child: button),
            ],
          );
  }
}

class _Held extends InheritedWidget {
  const _Held({required this.isHeld, required super.child});

  final bool isHeld;

  @override
  bool updateShouldNotify(_Held old) => old.isHeld != isHeld;
}

class _Button extends StatelessWidget {
  const _Button({
    required this.isHeld,
    required this.isOnPicture,
    required this.onTap,
  });

  final bool isHeld;
  final bool isOnPicture;
  final VoidCallback onTap;

  static const Color _ivory = Color(0xFFFFFDF7);
  static const Color _night = Color(0x9904231A);

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Semantics(
      button: true,
      label: getTranslated(
          isHeld ? 'let_it_move_again' : 'stop_the_movement', context),
      child: Material(
        color: isOnPicture ? _night : palette.surface,
        shape: CircleBorder(
            side: BorderSide(
                color: isOnPicture
                    ? _ivory.withValues(alpha: .6)
                    : palette.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: ExcludeSemantics(
              child: Icon(
                  isHeld ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  size: 24,
                  color: isOnPicture ? _ivory : palette.primary),
            ),
          ),
        ),
      ),
    );
  }
}
