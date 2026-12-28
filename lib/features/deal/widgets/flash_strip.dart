import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How long the flash deal still runs. Without a deal that runs there is nothing to say, unless the strip was given [words] of its own.
class FlashStrip extends StatelessWidget {
  const FlashStrip({super.key, this.words, this.onTap});

  final String? words;
  final VoidCallback? onTap;

  static String _two(int part) => part.toString().padLeft(2, '0');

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: LavkooPane(
        kind: PaneKind.lamp,
        outline: RoundOutline(look.innerCorners),
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          Icon(Icons.bolt_rounded, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(said,
                textDirection: directionOf(said),
                maxLines: words == null ? 1 : null,
                overflow: words == null ? TextOverflow.ellipsis : null,
                style: textBold.copyWith(
                    fontSize: words == null ? 15 : 14,
                    height: 1.45,
                    color: ink)),
          ),
          if (runs) ...[
            const SizedBox(width: 12),
            Text(
                '${_two(left.inHours)}:${_two(left.inMinutes % 60)}:${_two(left.inSeconds % 60)}',
                textDirection: TextDirection.ltr,
                semanticsLabel: getTranslated('ends_in', context),
                style: look.figure(20, color: ink)),
          ],
          if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(forwardChevron(context), size: 16, color: ink),
          ],
        ]),
      ),
    );
  }
}
