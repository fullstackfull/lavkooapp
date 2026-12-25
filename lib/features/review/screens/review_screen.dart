import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';

class ReviewScreen extends StatelessWidget {
  final List<ReviewModel>? reviewList;
  const ReviewScreen({super.key, this.reviewList});

  @override
  Widget build(BuildContext context) => LavkooPage(
        title: getTranslated('reviews', context) ?? '',
        subtitle: '${reviewList?.length ?? 0}',
        slivers: [
          SliverToBoxAdapter(
            child: LavkooPanel(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                for (final (index, review)
                    in (reviewList ?? const <ReviewModel>[]).indexed) ...[
                  if (index > 0)
                    Divider(
                        height: 1,
                        color: LavkooLook.of(context).palette.border),
                  ReviewWidget(reviewModel: review),
                ],
              ]),
            ),
          ),
        ],
      );
}
