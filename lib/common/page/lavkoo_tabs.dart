import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/theme/experience/words_width.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The parts of one thing named beside each other, however many they are: a row to push aside, and
/// light under the name that is open. It travels to the next one and can be caught on the way.
class LavkooTabs extends StatefulWidget {
  const LavkooTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
    this.edge = 16,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;

  /// The air before the first name and after the last.
  final double edge;

  static const double _height = 48;
  static const double _beside = 12;
  static const double _least = 52;
  static const double _light = 3;

  @override
  State<LavkooTabs> createState() => _LavkooTabsState();
}

class _LavkooTabsState extends State<LavkooTabs> {
  final ScrollController _row = ScrollController();

  static TextStyle _written(Color ink) =>
      tajawalHeavy.copyWith(fontSize: 16, height: 1.3, color: ink);

  List<double> _widths(BuildContext context) => [
        for (final label in widget.labels)
          (widthOfWords(context, label, _written(Colors.black)).ceilToDouble() +
                  LavkooTabs._beside * 2)
              .clamp(LavkooTabs._least, double.infinity)
      ];

  @override
  void didUpdateWidget(LavkooTabs old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _bringIntoSight();
  }

  void _bringIntoSight() {
    if (!_row.hasClients) return;
    final widths = _widths(context);
    final place = _row.position;
    final middle = widget.edge +
        widths.take(widget.index).fold(0.0, (sum, one) => sum + one) +
        widths[widget.index] / 2;
    final to = (middle - place.viewportDimension / 2)
        .clamp(0.0, place.maxScrollExtent);
    final motion = LavkooMotion.of(context);
    if (motion.distance == 0) {
      _row.jumpTo(to);
    } else {
      _row.animateTo(to, duration: motion.duration, curve: motion.curve);
    }
  }

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final widths = _widths(context);
    final height = MediaQuery.textScalerOf(context)
        .scale(LavkooTabs._height)
        .clamp(LavkooTabs._height, LavkooTabs._height * 1.6);

    return SizedBox(
      height: height,
      child: Stack(children: [
        Positioned(
          left: widget.edge,
          right: widget.edge,
          bottom: 0,
          height: 1,
          child: ColoredBox(color: look.garden.line),
        ),
        SingleChildScrollView(
          controller: _row,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: widget.edge),
          child: LavkooFollow(
            to: widget.index.toDouble(),
            time: motion.distance > 0 ? motion.duration * .8 : Duration.zero,
            builder: (context, place, _) {
              final (from, to) = _placeOf(widths, place);
              return Stack(children: [
                PositionedDirectional(
                  start: from,
                  width: to - from,
                  top: 0,
                  bottom: 0,
                  child: _Light(look: look),
                ),
                Row(children: [
                  for (final (at, label) in widget.labels.indexed)
                    _name(look, motion, at, label, Size(widths[at], height)),
                ]),
              ]);
            },
          ),
        ),
      ]),
    );
  }

  /// Where the light begins and ends when it stands at [place], also between two names.
  (double, double) _placeOf(List<double> widths, double place) {
    final last = widths.length - 1;
    final before = place.floor().clamp(0, last);
    final after = (before + 1).clamp(0, last);
    final share = (place - before).clamp(0.0, 1.0);
    double beginningOf(int at) =>
        widths.take(at).fold(0.0, (sum, one) => sum + one);

    return (
      lerpDouble(beginningOf(before), beginningOf(after), share)!,
      lerpDouble(beginningOf(before) + widths[before],
          beginningOf(after) + widths[after], share)!,
    );
  }

  Widget _name(
      LavkooLook look, LavkooMotion motion, int at, String label, Size room) {
    final isOpen = at == widget.index;

    return Semantics(
      button: true,
      selected: isOpen,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        borderRadius: look.innerCorners,
        onTap: () {
          if (!isOpen) LavkooTouch.selection();
          widget.onSelect(at);
        },
        child: SizedBox.fromSize(
          size: room,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: motion.duration * .6,
              style:
                  _written(isOpen ? look.palette.text : look.palette.mutedText),
              child: Text(label,
                  maxLines: 1,
                  softWrap: false,
                  textDirection: directionOf(label)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of light and the pool it throws up behind the name.
class _Light extends StatelessWidget {
  const _Light({required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) {
    final garden = look.garden;
    final glow = garden.lampGlow;

    return Stack(children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              stops: const [0, .8],
              colors: [
                glow.withValues(alpha: glow.a * .5),
                glow.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: LavkooTabs._light,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: garden.lamp,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        ),
      ),
    ]);
  }
}
