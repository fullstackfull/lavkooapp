import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Less and more of what is already in the basket, each side of the count, which rolls to what the
/// server said.
class LavkooStepper extends StatelessWidget {
  const LavkooStepper({
    super.key,
    required this.look,
    required this.quantity,
    required this.isRemoving,
    required this.isBusy,
    required this.onLess,
    required this.onMore,
    this.isOverPhoto = false,
  });

  final LavkooLook look;
  final int quantity;

  /// The next step down takes the product out of the basket.
  final bool isRemoving;

  /// The server is being asked: the count stays the one it last confirmed.
  final bool isBusy;
  final VoidCallback onLess;
  final VoidCallback onMore;

  /// Whether it lies on a picture, on a plate of its own like every button there.
  final bool isOverPhoto;

  static const double height = 48;
  static const double _plate = 44;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final garden = look.garden;
    final words = getTranslated('quantity', context) ?? '';

    return SizedBox(
      height: height,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          height: _plate,
          decoration: BoxDecoration(
            color: isOverPhoto
                ? look.isDark
                    ? const Color(0xB3041A12)
                    : const Color(0xE6FFFFFF)
                : garden.fill,
            borderRadius: BorderRadius.circular(
                look.shape.radiusButton.clamp(0, _plate / 2)),
            border: Border.all(color: garden.line),
          ),
        ),
        Row(children: [
          _step(
            '$words -',
            isRemoving ? Icons.delete_outline_rounded : Icons.remove_rounded,
            isRemoving ? palette.error : palette.text,
            onLess,
          ),
          Expanded(
            child: Center(
              child: AnimatedOpacity(
                duration: LavkooMotion.of(context).duration * .4,
                opacity: isBusy ? .45 : 1,
                child: LavkooRoll(quantity,
                    style: look.figure(17, color: palette.text)),
              ),
            ),
          ),
          _step('$words +', Icons.add_rounded, palette.primary, onMore),
        ]),
      ]),
    );
  }

  Widget _step(String label, IconData icon, Color color, VoidCallback onTap) {
    void step() {
      LavkooTouch.selection();
      onTap();
    }

    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        radius: 24,
        onTap: isBusy ? null : step,
        child: SizedBox(
            width: 48, height: 48, child: Icon(icon, size: 20, color: color)),
      ),
    );
  }
}
