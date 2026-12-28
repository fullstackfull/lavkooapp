import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How far a sound or a film has come: the way that was played is lit, and a small lamp stands where it is now. The lamp is drawn to another
/// place, or a touch puts it there.
class PlayedWay extends StatefulWidget {
  const PlayedWay({
    super.key,
    required this.place,
    required this.whole,
    required this.onSeek,
  });

  final Duration place;

  /// Zero while it is not known.
  final Duration whole;
  final ValueChanged<Duration> onSeek;

  @override
  State<PlayedWay> createState() => _PlayedWayState();
}

class _PlayedWayState extends State<PlayedWay> {
  /// Where a finger holds the lamp.
  double? _held;

  static const double _step = .05;

  double get _share => widget.whole == Duration.zero
      ? 0
      : (widget.place.inMilliseconds / widget.whole.inMilliseconds)
          .clamp(0.0, 1.0);

  static String _written(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  String _after(double share, double step) =>
      _written(widget.whole * (share + step).clamp(0, 1));

  void _seek(double share) => widget.onSeek(widget.whole * share.clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isKnown = widget.whole != Duration.zero;
    final share = _held ?? _share;
    Text time(Duration time) =>
        Text(_written(time), style: look.figure(15, color: look.palette.text));

    // It runs from the left in every language, as its time does.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(children: [
        time(widget.whole * share),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            slider: true,
            label: getTranslated('place_in_it', context),
            value: _written(widget.whole * share),
            increasedValue: isKnown ? _after(share, _step) : null,
            decreasedValue: isKnown ? _after(share, -_step) : null,
            onIncrease: isKnown ? () => _seek(share + _step) : null,
            onDecrease: isKnown ? () => _seek(share - _step) : null,
            child: LayoutBuilder(builder: (context, room) {
              double at(double x) => (x / room.maxWidth).clamp(0.0, 1.0);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: isKnown
                    ? (touch) => _seek(at(touch.localPosition.dx))
                    : null,
                onHorizontalDragUpdate: isKnown
                    ? (touch) =>
                        setState(() => _held = at(touch.localPosition.dx))
                    : null,
                onHorizontalDragEnd: isKnown
                    ? (_) {
                        _seek(share);
                        setState(() => _held = null);
                      }
                    : null,
                child: CustomPaint(
                  size: const Size(double.infinity, 48),
                  painter: _WayPainter(share,
                      garden: look.garden, isHeld: _held != null),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 12),
        time(widget.whole),
      ]),
    );
  }
}

class _WayPainter extends CustomPainter {
  const _WayPainter(this.share, {required this.garden, required this.isHeld});

  final double share;
  final GardenColors garden;
  final bool isHeld;

  static const double _thick = 4;
  static const double _lamp = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final at = Offset(_lamp + (size.width - _lamp * 2) * share, middle);
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _thick;

    canvas
      ..drawLine(Offset(_lamp, middle), Offset(size.width - _lamp, middle),
          line..color = garden.strongLine)
      ..drawLine(Offset(_lamp, middle), at, line..color = garden.sand)
      ..drawCircle(at, _lamp * (isHeld ? 2.4 : 1.8),
          Paint()..color = garden.sandBright.withValues(alpha: .28))
      ..drawCircle(at, _lamp, Paint()..color = garden.sand);
  }

  @override
  bool shouldRepaint(_WayPainter old) =>
      old.share != share || old.garden != garden || old.isHeld != isHeld;
}
