import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Why an order was not taken, right over the button it was given with. It stays until the next one
/// is given, and takes no room where there is nothing to say.
class OrderRefusal extends StatelessWidget {
  const OrderRefusal(this.reason, {super.key});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooGrows(
      duration: LavkooMotion.of(context).duration * .8,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: reason == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: look.garden.backFill,
                  borderRadius: look.innerCorners,
                ),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 19, color: look.garden.back),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(reason!,
                        style: textBold.copyWith(
                            fontSize: 14,
                            height: 1.4,
                            color: look.palette.text)),
                  ),
                ]),
              ),
            ),
    );
  }
}
