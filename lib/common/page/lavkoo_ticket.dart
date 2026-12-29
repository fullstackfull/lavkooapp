import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A coupon as a real ticket: a bite at both ends of the line it is torn along, and that line in
/// dots.
class LavkooTicket extends StatelessWidget {
  /// One that lies: what it is worth stands before the line, what it says after it.
  const LavkooTicket({
    super.key,
    required Widget this.worth,
    required this.child,
    this.worthShare = .34,
    this.kind = PaneKind.solid,
    this.isSpent = false,
    this.onTap,
    this.label,
  })  : foot = null,
        footHeight = null;

  /// One that stands: all it says is above the line, and [foot], [footHeight] high, is what is torn
  /// off, such as its [LavkooCode].
  const LavkooTicket.standing({
    super.key,
    required this.child,
    required Widget this.foot,
    required double this.footHeight,
    this.kind = PaneKind.solid,
    this.isSpent = false,
    this.onTap,
    this.label,
  })  : worth = null,
        worthShare = 0;

  /// The stub of one that lies.
  final Widget? worth;
  final Widget child;

  /// How much of the ticket the stub takes.
  final double worthShare;
  final Widget? foot;
  final double? footHeight;
  final PaneKind kind;

  /// Whether it can no longer be used: it is there, without light.
  final bool isSpent;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final outline = foot == null
        ? TicketOutline(tearAt: worthShare)
        : TicketOutline(foot: footHeight);
    final ticket = DecoratedBox(
      decoration: PaneDecoration.of(look, kind: kind, outline: outline),
      child: CustomPaint(
        painter: _TearPainter(
          outline: outline,
          direction: Directionality.of(context),
          colour: kind == PaneKind.lamp
              ? look.garden.lampCardInk.withValues(alpha: .4)
              : look.garden.strongLine,
        ),
        child: foot == null ? _lying() : _standing(),
      ),
    );

    return Opacity(
      opacity: isSpent ? .55 : 1,
      child: onTap == null
          ? ticket
          : LavkooPress(
              onTap: onTap, outline: outline, label: label, child: ticket),
    );
  }

  Widget _lying() => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: (worthShare * 1000).round(),
              child: Center(child: worth),
            ),
            Expanded(
              flex: 1000 - (worthShare * 1000).round(),
              child: child,
            ),
          ],
        ),
      );

  /// Where tickets beside each other are as high as the highest, the room that is over lies above
  /// the line.
  Widget _standing() => Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [child, SizedBox(height: footHeight, child: foot)],
      );
}

class _TearPainter extends CustomPainter {
  const _TearPainter(
      {required this.outline, required this.direction, required this.colour});

  final TicketOutline outline;
  final TextDirection direction;
  final Color colour;

  /// Between a bite and the first dot, and from one dot to the next.
  static const double _air = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final (one, other) = outline.tearIn(Offset.zero & size, direction);
    final dot = Paint()..color = colour;
    final way = other - one;
    final step = way / way.distance;
    for (var at = outline.bite + _air;
        at < way.distance - outline.bite - _air / 2;
        at += _air) {
      canvas.drawCircle(one + step * at, 1.2, dot);
    }
  }

  @override
  bool shouldRepaint(_TearPainter old) =>
      old.outline != outline ||
      old.direction != direction ||
      old.colour != colour;
}

/// A code that a tap copies. It answers where it was touched: it lights up, and its sign is a check
/// for as long as the code is fresh in the hand.
class LavkooCode extends StatefulWidget {
  const LavkooCode(this.code, {super.key, this.onCopied, this.size = 14});

  final String code;
  final VoidCallback? onCopied;
  final double size;

  @override
  State<LavkooCode> createState() => _LavkooCodeState();
}

class _LavkooCodeState extends State<LavkooCode> {
  static const Duration _fresh = Duration(milliseconds: 1600);
  static final PaneOutline _outline = RoundOutline.all(13);

  Timer? _dimming;
  bool get _isLit => _dimming?.isActive ?? false;

  void _copy() {
    Clipboard.setData(ClipboardData(text: widget.code));
    LavkooTouch.light();
    _dimming?.cancel();
    setState(() => _dimming = Timer(_fresh, () {
          if (mounted) setState(() {});
        }));
    widget.onCopied?.call();
  }

  @override
  void dispose() {
    _dimming?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final motion = LavkooMotion.of(context);
    final ink = _isLit ? garden.lampInk : look.palette.text;

    return LavkooPress(
      onTap: _copy,
      outline: _outline,
      label: '${getTranslated('copy', context)} ${widget.code}',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: garden.fill, borderRadius: BorderRadius.circular(13)),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: _isLit ? 1 : 0,
                duration: motion.distance > 0
                    ? Duration(milliseconds: _isLit ? 160 : 420)
                    : Duration.zero,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: garden.lamp,
                      borderRadius: BorderRadius.circular(13)),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsetsDirectional.only(start: 14, end: 12),
              child: Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(widget.code,
                        textDirection: TextDirection.ltr,
                        style: textBold.copyWith(
                            fontSize: widget.size,
                            letterSpacing: .8,
                            color: ink)),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(_isLit ? Icons.check_rounded : Icons.copy_rounded,
                    size: 17, color: ink),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
