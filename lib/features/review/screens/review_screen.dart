import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/features/review/domain/models/review_sort.dart';
import 'package:syriapharmacy/features/review/widgets/guest_book.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// All that customers wrote of a product, read in the [GuestBook].
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, this.reviewList});

  /// What is read. Null stands for the reviews of the product whose page lies under this one, which come part by part.
  final List<ReviewModel>? reviewList;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final handed = widget.reviewList;
    final answer = handed == null ? context.watch<ReviewController>() : null;
    final count = handed?.length ?? answer?.countedReviews ?? 0;

    return LavkooPage(
      title: getTranslated('reviews', context) ?? '',
      subtitle: count == 0 ? null : countedWords(context, count, 'ratings'),
      controller: _scroll,
      slivers: [
        if (answer != null && count > 3)
          SliverToBoxAdapter(child: _Sorts(answer)),
        if (handed != null)
          _book(handed)
        else if (answer?.reviewList case final reviews?)
          _book(reviews, answer: answer)
        else
          SliverToBoxAdapter(
            child: answer!.isLoading
                ? const LavkooSkeleton(count: 3, height: 132)
                : LavkooAskAgain(onAsk: () => answer.getReviewList(1)),
          ),
      ],
    );
  }

  Widget _book(List<ReviewModel> reviews, {ReviewController? answer}) {
    if (reviews.isEmpty) {
      return SliverToBoxAdapter(
        child: LavkooEmpty(
            scene: LavkooScene.star,
            title: getTranslated('no_rating_and_review_found', context) ?? ''),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
          LavkooPage.gutter, 6, LavkooPage.gutter, 30),
      sliver: answer == null
          ? GuestBook(reviews: reviews)
          : LavkooPager(
              controller: _scroll,
              onPaginate: (part) async {
                await answer.getReviewList(part);
                return answer.currentPage == part;
              },
              totalSize: answer.totalReviews,
              offset: answer.currentPage,
              sliver: GuestBook(
                reviews: reviews,
                given: StarsGiven(
                  average: double.tryParse(answer.averageRating ?? '') ?? 0,
                  counts: [
                    for (var stars = 5; stars > 0; stars--)
                      answer.getStarCount(stars)
                  ],
                ),
              ),
            ),
    );
  }
}

class _Sorts extends StatelessWidget {
  const _Sorts(this.reviews);

  final ReviewController reviews;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 4, LavkooPage.gutter, 14),
        child: Row(children: [
          for (final sort in ReviewSort.values) ...[
            if (sort != ReviewSort.values.first) const SizedBox(width: 8),
            LavkooChip(getTranslated(sort.label, context) ?? '',
                isOn: reviews.sort == sort, onTap: () => reviews.sortBy(sort)),
          ],
        ]),
      );
}
