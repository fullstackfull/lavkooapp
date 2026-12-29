import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// A board across the page that things stand on side by side, and under it what is told of each,
/// from the same line on.
class LavkooShelf extends StatelessWidget {
  const LavkooShelf(
      {super.key,
      required this.standing,
      required this.told,
      this.places = 2,
      this.gutter = 20});

  /// As many as there are, up to [places]. A place that is left stays empty.
  final List<Widget> standing;
  final List<Widget> told;
  final int places;
  final double gutter;

  static const double _between = 16;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(alignment: Alignment.bottomCenter, children: [
          const LavkooBoard(),
          Padding(
            padding: const EdgeInsets.only(bottom: LavkooBoard.top),
            child: _row(standing),
          ),
        ]),
        const SizedBox(height: 4),
        IntrinsicHeight(
            child: _row(told, alignment: CrossAxisAlignment.stretch)),
      ]);

  Widget _row(List<Widget> parts,
          {CrossAxisAlignment alignment = CrossAxisAlignment.end}) =>
      Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: Row(crossAxisAlignment: alignment, children: [
          for (var place = 0; place < places; place++) ...[
            if (place > 0) const SizedBox(width: _between),
            Expanded(
                child: parts.elementAtOrNull(place) ?? const SizedBox.shrink()),
          ],
        ]),
      );
}

/// The board itself: what is seen of it from above, its lit front, and its shade.
class LavkooBoard extends StatelessWidget {
  const LavkooBoard({super.key});

  static const double height = 26;

  /// Of its height, what lies under the line things stand on.
  static const double top = 21;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return CustomPaint(
      size: const Size.fromHeight(height),
      painter: _BoardPainter(
        above: look.garden.sandBright.withValues(alpha: look.isDark ? .3 : .55),
        front: [look.garden.sandBright, look.garden.sand],
        shade: look.isDark ? const Color(0x73000000) : const Color(0x24123328),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(
      {required this.above, required this.front, required this.shade});

  final Color above;
  final List<Color> front;
  final Color shade;

  static const double _seen = 8;
  static const double _front = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final board = Rect.fromLTWH(0, _seen, size.width, _front);
    final under = Rect.fromLTRB(0, board.bottom, size.width, size.height);

    canvas
      ..drawRect(Rect.fromLTWH(0, 0, size.width, _seen), Paint()..color = above)
      ..drawRect(
          under,
          Paint()
            ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [shade, shade.withValues(alpha: 0)])
                .createShader(under))
      ..drawRect(
          board,
          Paint()
            ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: front)
                .createShader(board));
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.above != above || old.shade != shade || old.front != front;
}
