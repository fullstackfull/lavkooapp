import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Says of when the prices on screen are, while the shop cannot be asked. It goes as soon as the shop answers.
class KeptCopyNote extends StatelessWidget {
  const KeptCopyNote({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime?>(
        valueListenable: HowFresh.shownSince,
        builder: (context, since, _) {
          if (since == null) return const SizedBox.shrink();
          final look = LavkooLook.of(context);

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: look.palette.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: look.innerCorners,
                    side: BorderSide(color: look.garden.strongLine)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(
                    getTranslated('prices_are_of', context)!.replaceAll(
                        '{time}', DateConverter.shortMomentOf(since)),
                    textAlign: TextAlign.center,
                    style: textMedium.copyWith(
                        fontSize: 13.5, height: 1.5, color: look.palette.text),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
