import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How long the flash deal still runs. Without a deal that runs there is nothing to say, unless the strip was given [words] of its own.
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
    final palette = look.palette;
    String two(int part) => part.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: palette.accent,
        borderRadius: look.innerCorners,
        child: InkWell(
          borderRadius: look.innerCorners,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(Icons.bolt_rounded, color: palette.onAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    words ??
                        deal.flashDeal?.title ??
                        getTranslated('flash_deal', context) ??
                        '',
                    maxLines: words == null ? 1 : null,
                    overflow: words == null ? TextOverflow.ellipsis : null,
                    style: textBold.copyWith(
                        fontSize: words == null ? 14.5 : 13.5,
                        height: 1.45,
                        color: palette.onAccent)),
              ),
              if (runs) ...[
                const SizedBox(width: 10),
                Text(
                    '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                    textDirection: TextDirection.ltr,
                    semanticsLabel: getTranslated('ends_in', context),
                    style: tajawalHeavy.copyWith(
                        fontSize: 16,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: palette.onAccent)),
              ],
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(forwardChevron(context),
                    size: 14, color: palette.onAccent),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
