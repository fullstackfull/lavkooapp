import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class ReferHintView extends StatelessWidget {
  final List<String> hintList;
  const ReferHintView({super.key, required this.hintList});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPanel(
      title: getTranslated('how_it_works', context),
      icon: Icons.info_outline_rounded,
      child: Column(children: [
        for (final (index, hint) in hintList.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              LavkooMark(
                size: 36,
                picture: Center(
                  child: Text('${index + 1}',
                      textScaler: TextScaler.noScaling,
                      style: textBold.copyWith(
                          fontSize: 15, height: 1, color: palette.primary)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(hint,
                    style: textRegular.copyWith(
                        fontSize: 15, height: 1.6, color: palette.text)),
              ),
            ]),
          ),
      ]),
    );
  }
}
