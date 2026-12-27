import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class OverallRatingWidget extends StatelessWidget {
  final double averageRating;
  final int totalReviews;
  final int fiveStar;
  final int fourStar;
  final int threeStar;
  final int twoStar;
  final int oneStar;

  const OverallRatingWidget({
    super.key,
    required this.averageRating,
    required this.totalReviews,
    required this.fiveStar,
    required this.fourStar,
    required this.threeStar,
    required this.twoStar,
    required this.oneStar,
  });

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final stars = {
      5: fiveStar,
      4: fourStar,
      3: threeStar,
      2: twoStar,
      1: oneStar,
    };

    return Row(children: [
      Column(children: [
        Text(averageRating.toStringAsFixed(1),
            style: tajawalBlack.copyWith(
                fontSize: 44, height: 1.1, color: palette.text)),
        const SizedBox(height: 4),
        RatingBarIndicator(
          rating: averageRating,
          itemBuilder: (context, _) =>
              const Icon(Icons.star_rounded, color: BrandColors.star),
          unratedColor: palette.border,
          itemCount: 5,
          itemSize: 17,
        ),
        const SizedBox(height: 6),
        Text(countedWords(context, totalReviews, 'ratings'),
            style: textMedium.copyWith(fontSize: 13, color: palette.mutedText)),
      ]),
      const SizedBox(width: 22),
      Expanded(
        child: Column(children: [
          for (final MapEntry(key: star, value: count) in stars.entries)
            Semantics(
              label: '$star: $count',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(
                    width: 14,
                    child: Text('$star',
                        style: textMedium.copyWith(
                            fontSize: 13, color: palette.mutedText)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                          value: totalReviews > 0 ? count / totalReviews : 0,
                          minHeight: 7,
                          color: BrandColors.star,
                          backgroundColor: palette.surfaceAlt),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      ),
    ]);
  }
}
