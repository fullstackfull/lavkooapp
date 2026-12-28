import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What all reviews together come to: the average written large, and beside it how many gave each
/// number of stars.
class OverallRatingWidget extends StatelessWidget {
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

  final double averageRating;
  final int totalReviews;
  final int fiveStar;
  final int fourStar;
  final int threeStar;
  final int twoStar;
  final int oneStar;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final given = [fiveStar, fourStar, threeStar, twoStar, oneStar];

    return Row(children: [
      Column(children: [
        Text(averageRating.toStringAsFixed(1),
            style: look
                .figure(58, color: look.palette.text)
                .copyWith(height: 1.05)),
        const SizedBox(height: 6),
        RatingBarIndicator(
          rating: averageRating,
          itemBuilder: (_, __) =>
              Icon(Icons.star_rounded, color: BrandColors.star),
          unratedColor: look.garden.strongLine,
          itemSize: 18,
        ),
        const SizedBox(height: 6),
        Text(countedWords(context, totalReviews, 'ratings'),
            style: textMedium.copyWith(
                fontSize: 14, color: look.palette.mutedText)),
      ]),
      const SizedBox(width: 26),
      Expanded(
        child: Column(children: [
          for (final (index, count) in given.indexed)
            _Given(stars: 5 - index, count: count, of: totalReviews),
        ]),
      ),
    ]);
  }
}

class _Given extends StatelessWidget {
  const _Given({required this.stars, required this.count, required this.of});

  final int stars;
  final int count;
  final int of;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final style =
        look.figure(14, color: look.palette.mutedText).copyWith(height: 1.2);

    return Semantics(
      label: '$stars: $count',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 14, child: Text('$stars', style: style)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                  value: of > 0 ? count / of : 0,
                  minHeight: 5,
                  color: BrandColors.star,
                  backgroundColor: look.garden.line),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 30,
            child: Text('$count', textAlign: TextAlign.end, style: style),
          ),
        ]),
      ),
    );
  }
}
