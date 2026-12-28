import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Whether something is chosen or agreed to: a small lamp that is lit when it is, such as on the
/// corner of a picture in the basket or before the terms. It waits, paler, while the shop is asked.
class LavkooTick extends StatelessWidget {
  const LavkooTick({
    super.key,
    required this.label,
    required this.isChosen,
    required this.onTap,
    this.isAsking = false,
  });

  final String label;
  final bool isChosen;
  final bool isAsking;
  final VoidCallback onTap;

  /// Of the finger; the lamp in its middle is [_lamp].
  static const double size = 48;
  static const double _lamp = 28;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final time = LavkooMotion.of(context).duration * .5;

    return Semantics(
      checked: isChosen,
      label: label,
      enabled: !isAsking,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: isAsking
            ? null
            : () {
                LavkooTouch.selection();
                onTap();
              },
        child: SizedBox.square(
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
        ),
      ),
    );
  }
}
