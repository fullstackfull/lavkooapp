import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Whether something is chosen or agreed to: a small lamp that is lit when it is, such as on the
/// corner of a picture in the basket or before the terms. It waits, paler, while the shop is asked.
/// With [words] beside it the whole line is one thing to touch and is read once.
class LavkooTick extends StatelessWidget {
  const LavkooTick({
    super.key,
    required this.label,
    required this.isChosen,
    required this.onTap,
    this.isAsking = false,
    this.words,
  });

  final String label;
  final bool isChosen;
  final bool isAsking;
  final VoidCallback onTap;

  /// What [label] says, as it is to be read on the page.
  final Text? words;

  /// Of the finger; the lamp in its middle is [_lamp].
  static const double size = 48;
  static const double _lamp = 28;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final words = this.words;

    return Semantics(
      checked: isChosen,
      label: label,
      enabled: !isAsking,
      child: InkWell(
        customBorder: words == null
            ? const CircleBorder()
            : RoundedRectangleBorder(borderRadius: look.innerCorners),
        onTap: isAsking
            ? null
            : () {
                LavkooTouch.selection();
                onTap();
              },
        child: words == null
            ? _lampOf(context, look)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                _lampOf(context, look),
                Flexible(child: ExcludeSemantics(child: words)),
                const SizedBox(width: 8),
              ]),
      ),
    );
  }

  Widget _lampOf(BuildContext context, LavkooLook look) {
    final garden = look.garden;
    final time = LavkooMotion.of(context).duration * .5;

    return SizedBox.square(
      dimension: size,
      child: Center(
        child: AnimatedOpacity(
          duration: time,
          opacity: isAsking ? .5 : 1,
          child: AnimatedContainer(
            duration: time,
            width: _lamp,
            height: _lamp,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: look.palette.surface,
              gradient: isChosen ? garden.lamp : null,
              border: Border.all(
                color: isChosen ? look.palette.background : garden.sand,
                width: isChosen ? 2 : 1.6,
              ),
            ),
            child: isChosen
                ? Icon(Icons.check_rounded, size: 17, color: garden.lampInk)
                : null,
          ),
        ),
      ),
    );
  }
}
