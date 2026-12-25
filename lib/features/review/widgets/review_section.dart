import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/widgets/overall_rating_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';
import 'package:provider/provider.dart';

class ReviewSection extends StatelessWidget {
  final ProductDetailsController details;
  const ReviewSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) =>
      Consumer<ReviewController>(builder: (context, controller, _) {
        final reviews = controller.reviewList ?? [];
        final hasMore = reviews.length < controller.totalReviews;

        return LavkooPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OverallRatingWidget(
              averageRating:
                  double.tryParse(controller.averageRating ?? '0') ?? 0.0,
              totalReviews: controller.totalReviews,
              fiveStar: controller.getStarCount(5),
              fourStar: controller.getStarCount(4),
              threeStar: controller.getStarCount(3),
              twoStar: controller.getStarCount(2),
              oneStar: controller.getStarCount(1),
            ),
            const SizedBox(height: 6),
            if (reviews.isEmpty)
              controller.isLoading
                  ? const LavkooSkeleton(
                      count: 3, height: 72, padding: EdgeInsets.only(top: 12))
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                          getTranslated(
                                  'no_rating_and_review_found', context) ??
                              '',
                          textAlign: TextAlign.center,
                          style: textMedium.copyWith(
                              fontSize: 15,
                              color: LavkooLook.of(context).palette.mutedText)))
            else
              Column(children: [
                for (final (index, review) in (reviews).indexed) ...[
                  if (index > 0)
                    Divider(
                        height: 1,
                        color: LavkooLook.of(context).palette.border),
                  ReviewWidget(reviewModel: review),
                ],
              ]),
            if (hasMore && reviews.isNotEmpty) ...[
              const SizedBox(height: 12),
              CustomButton(
                  isBorder: true,
                  isLoading: controller.isLoading,
                  buttonText: getTranslated('see_more_reviews', context),
                  onTap: () =>
                      controller.getReviewList(controller.currentPage + 1)),
            ],
          ]),
        );
      });
}
