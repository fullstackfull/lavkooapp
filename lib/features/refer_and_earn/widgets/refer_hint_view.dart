import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How it goes, one step under the other, each behind its large number.
class ReferHintView extends StatelessWidget {
  const ReferHintView({super.key, required this.hintList});

  final List<String> hintList;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(children: [
      LavkooHeading(getTranslated('how_it_works', context)!,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4)),
      for (final (index, hint) in hintList.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            SizedBox(
              width: 58,
              child: Text('${index + 1}',
                  style: look.figure(54, color: look.garden.sandText)),
            ),
            Expanded(
              child: Text(hint,
                  style: textMedium.copyWith(
                      fontSize: 16, height: 1.5, color: look.palette.text)),
            ),
          ]),
        ),
    ]);
  }
}
