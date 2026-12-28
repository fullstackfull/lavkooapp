import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How long the flash deal still runs, in a strip on a page that is about something else. Without a
/// deal that runs there is nothing to say, unless the strip was given [words] of its own.
class FlashStrip extends StatelessWidget {
  const FlashStrip({super.key, this.words, this.onTap});

  final String? words;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final deal = context.watch<FlashDealController>();
    final left = deal.duration ?? Duration.zero;
    final runs = left > Duration.zero;
    if (words == null && (deal.flashDeal == null || !runs)) {
      return const SizedBox.shrink();
    }
    final look = LavkooLook.of(context);
    final ink = look.garden.lampCardInk;
    final said = words ??
        deal.flashDeal?.title ??
        getTranslated('flash_deal', context) ??
        '';
    final clock = runs
        ? ThemeClock(
            left: left,
            label: getTranslated('ends_in', context),
            ink: ink,
            quiet: ink.withValues(alpha: .86),
            hasDays: left.inDays > 0,
            hasSeconds: left.inDays == 0,
            size: ThemeClock.smallest,
          )
        : null;
    final isStacked = hasLargeLetters(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: LavkooPane(
        kind: PaneKind.lamp,
        outline: RoundOutline(look.innerCorners),
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Column(children: [
          Row(children: [
            Icon(Icons.bolt_rounded, color: ink),
            const SizedBox(width: 10),
            Expanded(
              child: LavkooWholeWords(Text(said,
                  textDirection: directionOf(said),
                  textAlign: beginningOf(context),
                  style: textBold.copyWith(
                      fontSize: 14, height: 1.45, color: ink))),
            ),
            if (clock != null && !isStacked) ...[
              const SizedBox(width: 12),
              clock,
            ],
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(forwardChevron(context), size: 16, color: ink),
            ],
          ]),
          if (clock != null && isStacked) ...[
            const SizedBox(height: 8),
            clock,
          ],
        ]),
      ),
    );
  }
}
