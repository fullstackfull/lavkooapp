import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';

/// A round button that lies over a picture, or in the corner cut out of a pane: 48 for the finger,
/// 44 for the eye, or as large as it is asked to be.
class LavkooRoundGlass extends StatelessWidget {
  const LavkooRoundGlass({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.child,
    this.isOn = false,
    this.isLit = false,
    this.size = 44,
  }) : assert(icon != null || child != null);

  final IconData? icon;

  /// What stands in it where that is not simply an icon.
  final Widget? child;

  /// What a screen reader calls it.
  final String label;
  final VoidCallback? onTap;

  /// Whether what it stands for is chosen.
  final bool isOn;

  /// Whether it is the lamp of its card: the thing the card is for.
  final bool isLit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: LavkooPress(
        onTap: onTap,
        outline: RoundOutline.all(size / 2),
        label: label,
        isSelected: isOn ? true : null,
        gives: .92,
        child: SizedBox.square(
          dimension: math.max(48, size),
          child: Center(
            child: LavkooRoundPlate(
              size: size,
              isLit: isLit,
              child: child ??
                  Icon(icon,
                      size: size * .46, color: plateInk(look, isLit: isLit)),
            ),
          ),
        ),
      ),
    );
  }

  /// The colour of what stands on a plate.
  static Color plateInk(LavkooLook look, {required bool isLit}) =>
      isLit ? look.garden.lampInk : look.palette.text;
}

/// The plate such a button lies on, without being one.
class LavkooRoundPlate extends StatelessWidget {
  const LavkooRoundPlate({
    super.key,
    required this.child,
    this.size = 44,
    this.isLit = false,
  });

  final Widget child;
  final double size;
  final bool isLit;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isLit
            ? null
            : look.isDark
                ? const Color(0x9E041A12)
                : const Color(0xD6FFFFFF),
        gradient: isLit ? garden.lamp : null,
        border: Border.all(
          color: isLit
              ? const Color(0x66FFEECE)
              : look.isDark
                  ? const Color(0x33DCEEE2)
                  : garden.line,
        ),
        boxShadow: isLit
            ? [
                BoxShadow(
                    color: garden.lampGlow,
                    blurRadius: 18,
                    spreadRadius: -4,
                    offset: const Offset(0, 6))
              ]
            : null,
      ),
      child: IconTheme.merge(
        data:
            IconThemeData(color: LavkooRoundGlass.plateInk(look, isLit: isLit)),
        child: child,
      ),
    );
  }
}
