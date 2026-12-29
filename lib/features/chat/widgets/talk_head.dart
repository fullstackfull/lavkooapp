import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Over a talk, in the dark: who it is with or what it is about.
class TalkHead extends StatelessWidget {
  const TalkHead({
    super.key,
    required this.face,
    required this.name,
    required this.note,
    this.trailing,
    this.foot,
    this.nameLines = 1,
  });

  final Widget face;
  final String name;
  final String note;
  final Widget? trailing;
  final Widget? foot;
  final int nameLines;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final night = look.night;

    return LavkooNight(
      child: DecoratedBox(
        decoration: BoxDecoration(
            gradient: PaneDecoration.stageOf(night),
            borderRadius:
                BorderRadius.vertical(bottom: look.stageCorners.bottomLeft)),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Column(children: [
              Row(children: [
                LavkooRoundButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => LavkooPage.leave(context)),
                const SizedBox(width: 10),
                face,
                const SizedBox(width: 14),
                Expanded(child: _words(context, night)),
                if (trailing case final trailing?) trailing,
              ]),
              if (foot case final foot?)
                Padding(
                    padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                    child: foot),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _words(BuildContext context, LavkooLook night) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Text(name,
              maxLines: nameLines,
              overflow: TextOverflow.ellipsis,
              textDirection: directionOf(name),
              textAlign: beginningOf(context),
              style: tajawalBlack.copyWith(
                  fontSize: 18, height: 1.4, color: night.palette.text)),
        ),
        Text(note,
            style: textBold.copyWith(
                fontSize: 13.5, height: 1.5, color: night.garden.sandBright)),
      ]);
}
