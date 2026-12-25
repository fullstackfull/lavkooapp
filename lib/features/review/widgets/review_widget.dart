import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:readmore/readmore.dart';

class ReviewWidget extends StatelessWidget {
  final ReviewModel reviewModel;
  const ReviewWidget({super.key, required this.reviewModel});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final customer = reviewModel.customer;
    final photos = reviewModel.attachmentFullUrl ?? const [];
    final reply = reviewModel.reply;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipOval(
            child: CustomImageWidget(
                image: '${customer?.imageFullUrl?.path ?? ''}',
                width: 42,
                height: 42),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  customer == null
                      ? getTranslated('user_not_exist', context) ?? ''
                      : '${customer.fName ?? ''} ${customer.lName ?? ''}'
                          .trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      textBold.copyWith(fontSize: 14.5, color: palette.text)),
              if (reviewModel.createdAt != null)
                Text(DateConverter.compareDates(reviewModel.createdAt!),
                    style: textRegular.copyWith(
                        fontSize: 12.5, height: 1.6, color: palette.mutedText)),
            ]),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: '${reviewModel.rating?.toInt() ?? 0} / 5',
            excludeSemantics: true,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_rounded, size: 19, color: BrandColors.star),
              const SizedBox(width: 3),
              Text('${reviewModel.rating?.toInt() ?? 0}',
                  style:
                      tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
            ]),
          ),
        ]),
        if ((reviewModel.comment ?? '').isNotEmpty) ...[
          const SizedBox(height: 10),
          _Words(reviewModel.comment!),
        ],
        if (photos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => InkWell(
                onTap: () => showDialog(
                    context: context,
                    builder: (_) =>
                        ImageDialog(imageUrl: '${photos[index].path}')),
                child: ClipRRect(
                  borderRadius: look.innerCorners,
                  child: CustomImageWidget(
                      image: '${photos[index].path}', width: 76, height: 76),
                ),
              ),
            ),
          ),
        ],
        if (reply != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: palette.surfaceAlt, borderRadius: look.innerCorners),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 10, runSpacing: 2, children: [
                Text(getTranslated('reply_by_seller', context)!,
                    style: textBold.copyWith(
                        fontSize: 13.5, color: palette.primary)),
                Text(
                    DateConverter.dateTimeStringToMonthDateAndTime(
                        reply.createdAt!),
                    style: textRegular.copyWith(
                        fontSize: 12.5, color: palette.mutedText)),
              ]),
              const SizedBox(height: 6),
              _Words(reply.replyText ?? ''),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// What somebody wrote: its first lines, and the rest when it is asked for.
class _Words extends StatelessWidget {
  const _Words(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return ReadMoreText(words,
        trimMode: TrimMode.Line,
        trimLines: 3,
        textAlign: TextAlign.start,
        style: textRegular.copyWith(
            fontSize: 14.5, height: 1.65, color: palette.text),
        colorClickableText: palette.primary,
        trimCollapsedText: getTranslated('see_more', context)!,
        trimExpandedText: getTranslated('see_less', context)!);
  }
}
