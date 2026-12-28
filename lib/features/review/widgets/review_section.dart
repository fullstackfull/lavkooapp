import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/widgets/overall_rating_widget.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What customers say of a product. The newest stand on its page, and the page of all of them is one touch away.
class ReviewSection extends StatelessWidget {
  const ReviewSection({super.key});

  static const int _first = 3;

  @override
  Widget build(BuildContext context) {
    final answer = context.watch<ReviewController>();
    final reviews = answer.reviewList;
    final told = context
        .watch<ProductDetailsController>()
        .productDetailsModel
        ?.reviewsCount;
    final palette = LavkooLook.of(context).palette;
    final count = answer.countedReviews ?? told ?? 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('reviews', context) ?? '',
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 10),
          trailing: count == 0 ? null : LavkooTally(count)),
      if (reviews == null && answer.isLoading)
        const LavkooSkeleton(
            count: 2, height: 72, padding: EdgeInsets.fromLTRB(20, 4, 20, 0))
      else if (reviews == null || reviews.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
              getTranslated('no_rating_and_review_found', context) ?? '',
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.6, color: palette.mutedText)),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _average(answer),
            const SizedBox(height: 10),
            ReviewList(reviews: reviews.take(_first).toList()),
            if (count > _first)
              CustomButton(
                  isBorder: true,
                  buttonText: getTranslated('see_more_reviews', context),
                  onTap: () =>
                      RouterHelper.getReviewRoute(action: RouteAction.push)),
          ]),
        ),
    ]);
  }

  Widget _average(ReviewController answer) => OverallRatingWidget(
        averageRating: double.tryParse(answer.averageRating ?? '') ?? 0,
        totalReviews: answer.totalReviews,
        fiveStar: answer.getStarCount(5),
        fourStar: answer.getStarCount(4),
        threeStar: answer.getStarCount(3),
        twoStar: answer.getStarCount(2),
        oneStar: answer.getStarCount(1),
      );
}
