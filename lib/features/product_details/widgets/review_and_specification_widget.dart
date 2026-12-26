import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class ReviewAndSpecificationSectionWidget extends StatelessWidget {
  final double? averageReview;
  const ReviewAndSpecificationSectionWidget({super.key, this.averageReview});

  @override
  Widget build(BuildContext context) {
    final details = context.watch<ProductDetailsController>();
    if ((averageReview ?? 0) <= 0) {
      return LavkooHeading(getTranslated('product_details', context)!);
    }

    return LavkooSegments(
      labels: [
        getTranslated('specification', context)!,
        '${getTranslated('reviews', context)} · ${context.watch<ReviewController>().countedReviews ?? details.productDetailsModel?.reviewsCount ?? 0}',
      ],
      index: details.isReviewSelected ? 1 : 0,
      onSelect: (index) => details.selectReviewSection(index == 1),
    );
  }
}
