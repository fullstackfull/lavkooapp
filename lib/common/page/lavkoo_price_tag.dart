import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// How much is taken off a thing, on a tag that hangs from it by its cord. The words are those of [LavkooSaving], and so is the colour.
class LavkooPriceTag extends StatelessWidget {
  const LavkooPriceTag(this.saving, {super.key, this.cord = 14});

  final String saving;

  /// How far it hangs down.
  final double cord;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final (ground, ink) = LavkooSaving.coloursOf(look, look.palette.highlight,
        ink: look.experience.light.text);

    return CustomPaint(
      painter: _TagPainter(
          ground: ground,
          cord: look.garden.sand,
          shade: look.garden.shade,
          drop: cord),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, cord + 13, 14, 7),
        child: Text(
          saving,
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style:
              look.figure(17, color: ink).copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter(
      {required this.ground,
      required this.cord,
      required this.shade,
      required this.drop});

  final Color ground;
  final Color cord;
  final Color shade;
  final double drop;

  static const TagOutline _outline = TagOutline(
      tiedAt: AlignmentDirectional.topCenter,
      cut: 11,
      corner: 7,
      hole: 3,
      holeAt: 8);

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTRB(0, drop, size.width, size.height);
    final tag = _outline.pathOf(body, TextDirection.ltr);
    final hole = _outline.holeIn(body, TextDirection.ltr);
    final string = Paint()
      ..color = cord
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawShadow(tag, shade, 3, false)
      ..drawPath(tag, Paint()..color = ground)
      ..drawLine(hole, Offset(hole.dx - 4, 0), string)
      ..drawLine(hole, Offset(hole.dx + 4, 0), string);
  }

  @override
  bool shouldRepaint(_TagPainter old) =>
      old.ground != ground ||
      old.cord != cord ||
      old.shade != shade ||
      old.drop != drop;
}
