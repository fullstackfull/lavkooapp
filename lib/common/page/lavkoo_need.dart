import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Something an order cannot go on without, such as how it is sent or how it is paid. Its rim is
/// the lamp's while it is still to be chosen, and lies quiet once it is.
class LavkooNeed extends StatelessWidget {
  const LavkooNeed({
    super.key,
    required this.title,
    required this.isGiven,
    required this.onTap,
    this.icon,
    this.sign,
    this.note,
    this.trailing,
    this.isMissing = false,
    this.margin =
        const EdgeInsets.fromLTRB(LavkooPage.gutter, 4, LavkooPage.gutter, 14),
  });

  /// What was chosen, or what is to be chosen.
  final String title;
  final bool isGiven;
  final VoidCallback onTap;
  final IconData? icon;

  /// In place of [icon], such as the mark of a way to pay.
  final Widget? sign;
  final String? note;

  /// At the end of the title's line, such as what it costs.
  final Widget? trailing;

  /// The customer has asked to go on without it.
  final bool isMissing;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final rim = isMissing
        ? palette.warning
        : isGiven
            ? look.garden.line
            : look.garden.sand;

    return Padding(
      padding: margin,
      child: LavkooPress(
        onTap: onTap,
        outline: RoundOutline(look.innerCorners),
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 14, 10),
          decoration: BoxDecoration(
            color: isMissing ? look.garden.warningFill : look.garden.fill,
            borderRadius: look.innerCorners,
            border: Border.all(color: rim),
          ),
          child: Row(children: [
            sign ?? LavkooMark(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(title,
                          style: textBold.copyWith(
                              fontSize: 15, height: 1.4, color: palette.text)),
                    ),
                    if (trailing case final trailing?) ...[
                      const SizedBox(width: 10),
                      trailing,
                    ],
                  ]),
                  if (isMissing && !isGiven)
                    Text(getTranslated('needed_for_the_order', context)!,
                        style: textMedium.copyWith(
                            fontSize: 14, height: 1.5, color: palette.text))
                  else if (note case final note?)
                    Text(note,
                        style: textRegular.copyWith(
                            fontSize: 13,
                            height: 1.5,
                            color: palette.mutedText)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(forwardChevron(context), size: 20, color: palette.mutedText),
          ]),
        ),
      ),
    );
  }
}
