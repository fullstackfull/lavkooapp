import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readmore/readmore.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer wrote of a thing they bought, and what the shop answered them.
class WrittenReview extends StatelessWidget {
  const WrittenReview({super.key});

  @override
  Widget build(BuildContext context) {
    final reviews = context.watch<ReviewController>();
    final look = LavkooLook.of(context);
    final review = reviews.orderWiseReview;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: look.garden.fill, borderRadius: look.innerCorners),
      child: reviews.isLoading
          ? LavkooBones(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final share in const [.36, .9, .7])
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: LavkooBone.line(14, share: share)),
                  ]),
            )
          : review == null
              ? Text(getTranslated('no_review_found', context)!,
                  style: textRegular.copyWith(
                      fontSize: 14, color: look.palette.mutedText))
              : _Review(review),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review(this.review);

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final photos = review.attachmentFullUrl ?? const [];
    final reply = review.reply;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Semantics(
          label: '${review.rating}',
          child: Row(children: [
            for (var star = 1; star <= 5; star++)
              Icon(
                  star <= (review.rating ?? 0)
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: look.garden.sand),
          ]),
        ),
        const SizedBox(width: 10),
        if (review.createdAt case final day?) Expanded(child: _Day(day)),
      ]),
      const SizedBox(height: 8),
      _Words(review.comment ?? ''),
      if (photos.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final photo in photos)
              LavkooWindow(
                outline: RoundOutline.all(12),
                child: CustomImageWidget(
                    image: '${photo.path}', width: 56, height: 56),
              ),
          ]),
        ),
      if (reply != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsetsDirectional.only(start: 14),
          decoration: BoxDecoration(
              border: BorderDirectional(
                  start: BorderSide(color: look.garden.sand, width: 2))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(getTranslated('reply_by_seller', context)!,
                style:
                    textBold.copyWith(fontSize: 14, color: look.palette.text)),
            if (reply.createdAt case final day?) _Day(day),
            const SizedBox(height: 4),
            _Words(reply.replyText ?? ''),
          ]),
        ),
      ],
    ]);
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final String day;

  @override
  Widget build(BuildContext context) =>
      Text(DateConverter.dateTimeStringToMonthDateAndTime(day),
          style: textRegular.copyWith(
              fontSize: 13,
              height: 1.5,
              color: LavkooLook.of(context).palette.mutedText));
}

class _Words extends StatelessWidget {
  const _Words(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return ReadMoreText(
      words,
      trimMode: TrimMode.Line,
      trimLines: 3,
      style: textRegular.copyWith(
          fontSize: 14, height: 1.6, color: palette.text),
      colorClickableText: palette.primary,
      trimCollapsedText: getTranslated('view_moree', context)!,
      trimExpandedText: '  ${getTranslated('view_less', context)!}',
    );
  }
}
