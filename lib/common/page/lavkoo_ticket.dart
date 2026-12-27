import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';

/// A coupon as a real ticket: a bite at both ends of the line it is torn along, and that line in
/// dots. What stands before the line is what it is worth, what stands after it is what it says.
class LavkooTicket extends StatelessWidget {
  const LavkooTicket({
    super.key,
    required this.worth,
    required this.child,
    this.worthShare = .34,
    this.kind = PaneKind.solid,
    this.isSpent = false,
    this.onTap,
    this.label,
  });

  /// The stub.
  final Widget worth;
  final Widget child;

  /// How much of the ticket the stub takes.
  final double worthShare;
  final PaneKind kind;

  /// Whether it can no longer be used: it is there, without light.
  final bool isSpent;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final outline = TicketOutline(tearAt: worthShare);
    final ticket = DecoratedBox(
      decoration: PaneDecoration.of(look, kind: kind, outline: outline),
      child: CustomPaint(
        painter: _TearPainter(
          at: worthShare,
          direction: Directionality.of(context),
          colour: kind == PaneKind.lamp
              ? look.garden.lampCardInk.withValues(alpha: .4)
              : look.garden.strongLine,
        ),
        child: IntrinsicHeight(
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
        ),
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
}

class _TearPainter extends CustomPainter {
  const _TearPainter(
      {required this.at, required this.direction, required this.colour});

  final double at;
  final TextDirection direction;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * (direction == TextDirection.ltr ? at : 1 - at);
    final dot = Paint()..color = colour;
    for (double y = 16; y < size.height - 12; y += 7) {
      canvas.drawCircle(Offset(x, y), 1.2, dot);
    }
  }

  @override
  bool shouldRepaint(_TearPainter old) =>
      old.at != at || old.direction != direction || old.colour != colour;
}
