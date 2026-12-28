import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Reviews on a page of their own, on its bare ground.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, this.reviewList});

  final List<ReviewModel>? reviewList;

  @override
  Widget build(BuildContext context) {
    final reviews = reviewList ?? const <ReviewModel>[];

    return LavkooPage(
      title: getTranslated('reviews', context) ?? '',
      subtitle: countedWords(context, reviews.length, 'ratings'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(child: ReviewList(reviews: reviews)),
        ),
      ],
    );
  }
}
