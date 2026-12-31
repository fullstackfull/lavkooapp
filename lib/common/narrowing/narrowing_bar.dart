import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/narrowing_sheet.dart';
import 'package:syriapharmacy/common/narrowing/price_road.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The way to the questions a list is narrowed by, with how many of them are answered.
class NarrowingButton extends StatelessWidget {
  const NarrowingButton({
    super.key,
    required this.now,
    required this.offer,
    required this.onAnswer,
    this.onQuestions,
    this.isShort = false,
  });

  final Narrowing now;
  final NarrowingOffer Function(BuildContext context) offer;

  /// Told only of an answer that differs from what the list is narrowed by.
  final ValueChanged<Narrowing> onAnswer;
  final VoidCallback? onQuestions;

  /// Its mark alone, where other things share the line.
  final bool isShort;

  Future<void> _ask(BuildContext context) async {
    onQuestions?.call();
    final answer = await askForNarrowing(context, now: now, offer: offer);
    if (answer != null && answer != now) onAnswer(answer);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final words = getTranslated('sort_and_filter', context)!;
    final count = now.count;

    return LavkooPress(
      outline: RoundOutline.all(22),
      onTap: () => _ask(context),
      label: count > 0 ? '$words, $count' : words,
      child: Container(
        height: 44,
        padding: EdgeInsets.symmetric(horizontal: isShort ? 13 : 16),
        decoration: BoxDecoration(
          color: garden.fill,
          borderRadius: BorderRadius.circular(22),
          border:
              Border.all(color: count > 0 ? garden.sand : garden.strongLine),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.tune_rounded, size: 19, color: look.palette.text),
          if (!isShort) ...[
            const SizedBox(width: 8),
            Text(words,
                style: textBold.copyWith(
                    fontSize: 14, height: 1.3, color: look.palette.text)),
          ],
          if (count > 0) ...[
            const SizedBox(width: 8),
            LavkooCountMark(count),
          ],
        ]),
      ),
    );
  }
}

/// What a list was narrowed by. Each is a word that goes away with a touch, and the last word takes them all.
class NarrowedBy extends StatelessWidget {
  const NarrowedBy({super.key, required this.now, required this.onChange});

  final Narrowing now;
  final ValueChanged<Narrowing> onChange;

  List<(String, Narrowing)> _words(BuildContext context) => [
        if (now.order != ProductOrder.shops)
          (
            getTranslated(now.order.words, context)!,
            now.inOrder(ProductOrder.shops)
          ),
        if (now.hasPrices)
          (
            pricesWritten(context, now.least, now.most),
            now.between(null, null)
          ),
        if (now.kind != ProductKind.every)
          (
            getTranslated(now.kind.words, context)!,
            now.ofKind(ProductKind.every)
          ),
        if (now.isInStock)
          (getTranslated('only_in_stock', context)!, now.inStock(false)),
        if (now.isOnOffer)
          (getTranslated('only_on_offer', context)!, now.onOffer(false)),
        if (now.stars case final stars?)
          (starsWritten(context, stars), now.fromStars(stars)),
        for (final mark in now.marks) (mark.name, now.turningMark(mark)),
        for (final category in now.categories)
          if (now.partsOf(category) case final parts when parts.isNotEmpty)
            for (final part in parts)
              (
                part.name ?? '',
                parts.length == 1
                    ? now.turningPart(part).turning(category)
                    : now.turningPart(part)
              )
          else
            (category.name ?? '', now.turning(category)),
        for (final brand in now.brands)
          (brand.name ?? '', now.turningBrand(brand)),
        for (final author in now.authors)
          (author.name ?? '', now.turningAuthor(author)),
        for (final house in now.houses)
          (house.name ?? '', now.turningHouse(house)),
      ];

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final words = _words(context);

    return LavkooGrows(
      duration: motion.distance > 0 ? motion.duration : Duration.zero,
      curve: motion.curve,
      alignment: Alignment.topCenter,
      child: words.isEmpty
          ? const SizedBox(width: double.infinity)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Row(children: [
                for (final (word, without) in words)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _Word(word, onTap: () => onChange(without)),
                  ),
                if (words.length > 1)
                  TextButton(
                    onPressed: () {
                      LavkooTouch.selection();
                      onChange(const Narrowing());
                    },
                    child: Text(getTranslated('clear_all', context)!,
                        style: textBold.copyWith(
                            fontSize: 14,
                            color: LavkooLook.of(context).garden.sandText)),
                  ),
              ]),
            ),
    );
  }
}

class _Word extends StatelessWidget {
  const _Word(this.word, {required this.onTap});

  final String word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      outline: RoundOutline.all(22),
      onTap: () {
        LavkooTouch.selection();
        onTap();
      },
      label: '${getTranslated('remove', context)} $word',
      child: Container(
        height: 44,
        padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
        decoration: BoxDecoration(
            color: look.garden.strongFill,
            borderRadius: BorderRadius.circular(22)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(word,
              textDirection: directionOf(word),
              style: textBold.copyWith(
                  fontSize: 14, height: 1.3, color: look.palette.text)),
          const SizedBox(width: 6),
          Icon(Icons.close_rounded, size: 17, color: look.palette.mutedText),
        ]),
      ),
    );
  }
}
