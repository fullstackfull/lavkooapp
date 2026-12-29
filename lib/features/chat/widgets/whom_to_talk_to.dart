import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The two a customer can talk to: who brings the orders, and the shops they come from.
class WhomToTalkTo extends StatelessWidget {
  const WhomToTalkTo({super.key, required this.index, required this.onChoose});

  final int index;
  final ValueChanged<int> onChoose;

  static const List<(String, LavkooScene)> _both = [
    ('delivery-man', LavkooScene.van),
    ('vendor', LavkooScene.bagFull),
  ];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          for (final (at, (name, scene)) in _both.indexed) ...[
            if (at > 0) const SizedBox(width: 10),
            Expanded(
              child: _One(
                  name: getTranslated(name, context)!,
                  scene: scene,
                  isChosen: at == index,
                  onTap: () {
                    LavkooTouch.selection();
                    onChoose(at);
                  }),
            ),
          ],
        ]),
      );
}

class _One extends StatelessWidget {
  const _One(
      {required this.name,
      required this.scene,
      required this.isChosen,
      required this.onTap});

  final String name;
  final LavkooScene scene;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final outline = RoundOutline(look.innerCorners);

    return LavkooPress(
      onTap: onTap,
      outline: outline,
      isSelected: isChosen,
      label: name,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration * .6,
          height: 78,
          padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
          decoration: PaneDecoration.of(look,
              kind: isChosen ? PaneKind.lamp : PaneKind.inset,
              outline: outline),
          child: Row(children: [
            Expanded(
              child: Text(name,
                  style: tajawalHeavy.copyWith(
                      fontSize: 16,
                      height: 1.35,
                      color: isChosen
                          ? look.garden.lampCardInk
                          : look.palette.text)),
            ),
            LavkooStill(scene, size: 74),
          ]),
        ),
      ),
    );
  }
}
