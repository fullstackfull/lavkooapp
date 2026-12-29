import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A question of the customers. Touched, the shop answers it in a bubble under it, as in a talk.
class FaqExpansionTileWidget extends StatelessWidget {
  const FaqExpansionTileWidget({
    super.key,
    required this.question,
    required this.answer,
    required this.isOpen,
    required this.onTap,
  });

  final String question;
  final String answer;
  final bool isOpen;
  final VoidCallback onTap;

  static const Radius _round = Radius.circular(22);
  static const Radius _tail = Radius.circular(5);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          expanded: isOpen,
          child: LavkooPress(
            onTap: onTap,
            outline: RoundOutline(look.innerCorners),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 15),
              child: Row(children: [
                Expanded(
                  child: Text(question,
                      textDirection: directionOf(question),
                      textAlign: beginningOf(context),
                      style: tajawalHeavy.copyWith(
                          fontSize: 17.5,
                          height: 1.45,
                          color: isOpen
                              ? look.garden.sandText
                              : look.palette.text)),
                ),
                const SizedBox(width: 14),
                AnimatedRotation(
                  turns: isOpen ? .125 : 0,
                  duration: motion.duration,
                  curve: motion.curve,
                  child: Icon(Icons.add_rounded,
                      size: 26, color: look.garden.sandText),
                ),
              ]),
            ),
          ),
        ),
        LavkooGrows(
          duration: motion.duration,
          curve: motion.curve,
          alignment: Alignment.topCenter,
          child: isOpen
              ? _answered(context, look)
              : const SizedBox(width: double.infinity),
        ),
        Divider(height: 1, color: look.garden.line),
      ]),
    );
  }

  Widget _answered(BuildContext context, LavkooLook look) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 34, top: 2, bottom: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: PaneDecoration.stageOf(look.night),
            borderRadius: const BorderRadiusDirectional.only(
                topStart: _tail,
                topEnd: _round,
                bottomStart: _round,
                bottomEnd: _round),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Text(answer,
                textDirection: directionOf(answer),
                textAlign: beginningOf(context),
                style: textRegular.copyWith(
                    fontSize: 16, height: 1.7, color: look.night.palette.text)),
          ),
        ),
      );
}
