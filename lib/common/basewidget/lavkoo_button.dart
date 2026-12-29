import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the work behind a button has come to.
enum ButtonStage { ready, working, done, failed }

/// The button of a look: filled, lit or outlined as the theme says, at least 48 dp high, and the
/// same size whatever stage its work is at.
class LavkooButton extends StatefulWidget {
  const LavkooButton({
    super.key,
    required this.look,
    required this.label,
    required this.onTap,
    this.stage = ButtonStage.ready,
    this.stageLabel,
    this.note,
    this.isQuiet = false,
    this.icon,
    this.color,
    this.textColor,
    this.borderColor,
    this.rim,
    this.air = 12,
    this.fontSize = 15,
    this.height = 50,
  });

  final LavkooLook look;
  final String label;
  final VoidCallback? onTap;
  final ButtonStage stage;

  /// What a screen reader hears, and the eye reads once the work is over, in place of [label].
  final String? stageLabel;

  /// A figure under its words, such as the sum it is pressed for, while it is ready.
  final Widget? note;

  /// The second button of a pair: an outline, whatever the theme's buttons are.
  final bool isQuiet;
  final Widget? icon;
  final Color? color;
  final Color? textColor;
  final Color? borderColor;

  /// A line round a filled button, which keeps it apart from the picture it stands on.
  final Color? rim;

  /// The air on each side of its words.
  final double air;
  final double fontSize;
  final double height;

  @override
  State<LavkooButton> createState() => _LavkooButtonState();
}

class _LavkooButtonState extends State<LavkooButton> {
  bool _isPressed = false;

  /// The thin edge that catches the light on a lit button.
  static const Color _rimOfLight = Color(0x4DFFF3DC);

  bool get _isIdle =>
      widget.stage == ButtonStage.ready || widget.stage == ButtonStage.failed;

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final palette = look.palette;
    final motion = LavkooMotion.of(context);
    final time = motion.duration * .6;
    final isOff = widget.onTap == null && widget.stage == ButtonStage.ready;
    final hasLine = look.shape.borderWidth > 0;
    // The theme's outline has no ground, so the colours a caller chose for a filled button, the ground
    // and the words on it, are not for it. A pair's second button is given its own on purpose.
    final isThemeOutline =
        !widget.isQuiet && look.components.button == LookButton.outline;
    final isOutline = widget.isQuiet || isThemeOutline;
    final color = switch (widget.stage) {
      ButtonStage.failed => palette.error,
      _ => widget.color ?? palette.primary,
    };
    final line = widget.stage == ButtonStage.failed ||
            isThemeOutline && widget.color == palette.error
        ? palette.error
        : isThemeOutline
            ? palette.primary
            : look.garden.strongLine;
    final ink = switch (widget.stage) {
      _ when isOff => palette.mutedText,
      ButtonStage.failed when !isOutline =>
        look.isDark ? palette.background : Colors.white,
      _ when isThemeOutline => line,
      ButtonStage.failed => palette.error,
      _ => widget.textColor ?? (isOutline ? palette.text : palette.onPrimary),
    };
    final corners = BorderRadius.circular(look.shape.radiusButton);
    final gradient = !isOff &&
            !isOutline &&
            widget.color == null &&
            widget.stage != ButtonStage.failed
        ? look.buttonGradient
        : null;

    return Semantics(
      button: true,
      enabled: widget.onTap != null && _isIdle,
      liveRegion: widget.stage != ButtonStage.ready,
      label: widget.stage == ButtonStage.ready
          ? widget.label
          : widget.stageLabel ?? widget.label,
      excludeSemantics: true,
      onTap: _isIdle ? widget.onTap : null,
      child: AnimatedScale(
        scale: _isPressed && motion.distance > 0 ? .975 : 1,
        duration: motion.duration * .3,
        child: AnimatedContainer(
          duration: time,
          height: widget.height,
          decoration: BoxDecoration(
            color: gradient != null
                ? null
                : isOff
                    ? look.garden.strongFill
                    : isOutline
                        ? (isThemeOutline ? null : widget.color) ??
                            (isThemeOutline
                                ? palette.surface.withValues(alpha: 0)
                                : look.garden.fill)
                        : color,
            gradient: gradient,
            borderRadius: corners,
            boxShadow: gradient == null ? null : lampShade(look),
            border: isOutline && !isOff
                ? Border.all(
                    color: (isThemeOutline ? null : widget.borderColor) ?? line,
                    width: 1.2)
                : widget.rim != null
                    ? Border.all(color: widget.rim!)
                    : gradient != null && hasLine
                        ? Border.all(color: _rimOfLight)
                        : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: corners,
              highlightColor: const Color(0x2EFFFFFF),
              // A button that is at work takes no second order.
              onTap: _isIdle ? widget.onTap : null,
              onHighlightChanged: (isDown) =>
                  setState(() => _isPressed = isDown),
              child: Center(
                child: AnimatedSwitcher(
                  duration: time,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: motion.distance > 0
                        ? ScaleTransition(
                            scale: Tween<double>(begin: .85, end: 1)
                                .animate(animation),
                            child: child)
                        : child,
                  ),
                  child: KeyedSubtree(
                      key: ValueKey(widget.stage), child: _face(ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(Color ink) => switch (widget.stage) {
        ButtonStage.working => LavkooRings(width: 44, color: ink),
        ButtonStage.done =>
          _words(widget.stageLabel ?? widget.label, ink, Icons.check_rounded),
        ButtonStage.failed =>
          _words(widget.stageLabel ?? widget.label, ink, Icons.refresh_rounded),
        ButtonStage.ready => _words(widget.label, ink, null, note: widget.note),
      };

  Widget _words(String text, Color ink, IconData? mark, {Widget? note}) =>
      Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.air),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (mark != null) ...[
              Icon(mark, size: 20, color: ink),
              const SizedBox(width: 6),
            ] else if (widget.icon != null) ...[
              IconTheme.merge(
                  data: IconThemeData(size: 20, color: ink),
                  child: widget.icon!),
              const SizedBox(width: 8),
            ],
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  maxLines: 1,
                  style:
                      textBold.copyWith(fontSize: widget.fontSize, color: ink),
                ),
                if (note != null)
                  DefaultTextStyle.merge(
                      style: TextStyle(color: ink), child: note),
              ],
            ),
          ]),
        ),
      );
}

/// A button whose work is a question to the server, and which shows its answer.
///
/// [onOrder] answers true when the server did it, false when it did not, and null when nothing was
/// asked of it -- a warning was shown instead. Success is never shown before that answer, and while
/// it is awaited no tap asks again.
class LavkooOrderButton extends StatefulWidget {
  const LavkooOrderButton({
    super.key,
    required this.look,
    required this.label,
    required this.onOrder,
    this.doneLabel,
    this.failedLabel,
    this.note,
    this.isBusy = false,
    this.isQuiet = false,
    this.icon,
    this.height = 50,
  });

  final LavkooLook look;
  final String label;
  final Future<bool?> Function() onOrder;
  final String? doneLabel;
  final String? failedLabel;

  /// See [LavkooButton.note].
  final Widget? note;

  /// Another button is asking the same thing: this one waits without a spinner of its own.
  final bool isBusy;
  final bool isQuiet;
  final Widget? icon;
  final double height;

  /// How long an answer stays on the button.
  static const Duration answerTime = Duration(milliseconds: 1600);

  @override
  State<LavkooOrderButton> createState() => _LavkooOrderButtonState();
}

class _LavkooOrderButtonState extends State<LavkooOrderButton> {
  ButtonStage _stage = ButtonStage.ready;
  Timer? _answer;
  int _refusals = 0;

  @override
  void dispose() {
    _answer?.cancel();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_stage == ButtonStage.working || widget.isBusy) return;
    _answer?.cancel();
    setState(() => _stage = ButtonStage.working);

    bool? isDone = false;
    try {
      isDone = await widget.onOrder();
    } finally {
      if (mounted) {
        _isFelt(isDone);
        setState(() {
          if (isDone == false) _refusals++;
          _stage = switch (isDone) {
            true => ButtonStage.done,
            false => ButtonStage.failed,
            null => ButtonStage.ready,
          };
        });
        _answer = Timer(LavkooOrderButton.answerTime,
            () => setState(() => _stage = ButtonStage.ready));
      }
    }
  }

  static void _isFelt(bool? isDone) {
    if (isDone == true) LavkooTouch.light();
    if (isDone == false) LavkooTouch.error();
  }

  @override
  Widget build(BuildContext context) => LavkooShake(
        refusals: _refusals,
        child: LavkooButton(
          look: widget.look,
          label: widget.label,
          stage: _stage,
          stageLabel: switch (_stage) {
            ButtonStage.done => widget.doneLabel,
            ButtonStage.failed => widget.failedLabel,
            _ => null,
          },
          note: widget.note,
          isQuiet: widget.isQuiet,
          icon: widget.icon,
          height: widget.height,
          onTap: widget.isBusy ? null : _ask,
        ),
      );
}
