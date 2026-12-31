import 'package:flutter/material.dart';
import 'package:readmore/readmore.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/product_details/screens/product_image_screen.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/features/review/widgets/guest_book.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Reviews under each other, a hairline between two.
class ReviewList extends StatelessWidget {
  const ReviewList({super.key, required this.reviews});

  final List<ReviewModel> reviews;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (index, review) in reviews.indexed) ...[
          if (index > 0)
            Divider(height: 1, color: LavkooLook.of(context).garden.line),
          ReviewWidget(reviewModel: review),
        ],
      ]);
}

/// What one customer says: who, how many stars, the words, the photographs, and what the shop
/// answered.
class ReviewWidget extends StatelessWidget {
  const ReviewWidget(
      {super.key, required this.reviewModel, this.isInABook = false});

  final ReviewModel reviewModel;

  /// Whether it stands in a [GuestBook], into which its photographs are put as prints.
  final bool isInABook;

  @override
  Widget build(BuildContext context) {
    final photos = reviewModel.attachmentFullUrl ?? const <ImageFullUrl>[];
    final words = reviewModel.comment?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Author(review: reviewModel),
        if (words.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Words(words),
        ],
        if (photos.isNotEmpty) ...[
          SizedBox(height: isInABook ? 16 : 12),
          isInABook ? _Prints(photos) : _Photos(photos),
        ],
        if (reviewModel.reply case final reply?) ...[
          const SizedBox(height: 14),
          _Answer(reply),
        ],
      ]),
    );
  }
}

class _Author extends StatelessWidget {
  const _Author({required this.review});

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final customer = review.customer;
    final stars = review.rating?.toInt() ?? 0;
    final name = customer == null
        ? getTranslated('user_not_exist', context) ?? ''
        : '${customer.fName ?? ''} ${customer.lName ?? ''}'.trim();

    return Row(children: [
      ClipOval(
        child: SizedBox.square(
          dimension: 44,
          child: CustomImageWidget(
              image: customer?.imageFullUrl?.path ?? '',
              instead: LavkooLetter(name)),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: directionOf(name),
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
          if (review.createdAt case final day?)
            Text(DateConverter.compareDates(day),
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.5, color: palette.mutedText)),
          if (review.isBoughtHere)
            Row(children: [
              Icon(Icons.check_rounded, size: 15, color: palette.mutedText),
              const SizedBox(width: 4),
              Flexible(
                child: Text(getTranslated('bought_here', context) ?? '',
                    style: textMedium.copyWith(
                        fontSize: 13, height: 1.5, color: palette.mutedText)),
              ),
            ]),
        ]),
      ),
      const SizedBox(width: 10),
      Semantics(
        label: '$stars / 5',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var star = 1; star <= 5; star++)
            Icon(Icons.star_rounded,
                size: 16,
                color: star <= stars
                    ? BrandColors.star
                    : LavkooLook.of(context).garden.strongLine),
        ]),
      ),
    ]);
  }
}

/// The photographs somebody took. They open over the whole screen, to be passed through.
class _Photos extends StatelessWidget {
  const _Photos(this.photos);

  final List<ImageFullUrl> photos;

  static const double _size = 84;

  @override
  Widget build(BuildContext context) {
    final outline = RoundOutline(LavkooLook.of(context).innerCorners);

    return SizedBox(
      height: _size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) => LavkooPress(
          outline: outline,
          label: '${index + 1} / ${photos.length}',
          onTap: () => _open(context, photos, index),
          child: SizedBox.square(
            dimension: _size,
            child: LavkooWindow(
              outline: outline,
              child: CustomImageWidget(image: photos[index].path ?? ''),
            ),
          ),
        ),
      ),
    );
  }
}

/// The same photographs as they lie in a [GuestBook], beside and under each other.
class _Prints extends StatelessWidget {
  const _Prints(this.photos);

  final List<ImageFullUrl> photos;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 14,
        children: [
          for (final (at, photo) in photos.indexed)
            LavkooPress(
              outline: RoundOutline.all(3),
              label: '${at + 1} / ${photos.length}',
              onTap: () => _open(context, photos, at),
              child: PrintInABook(
                  at: at, child: CustomImageWidget(image: photo.path ?? '')),
            ),
        ],
      );
}

void _open(BuildContext context, List<ImageFullUrl> photos, int first) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ProductImageScreen(
            title: getTranslated('reviews', context),
            imageList: photos,
            initial: first)));

/// What the shop answered, set in from the side it begins at.
class _Answer extends StatelessWidget {
  const _Answer(this.reply);

  final Reply reply;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 0, 2),
      margin: const EdgeInsetsDirectional.only(start: 8),
      decoration: BoxDecoration(
        border: BorderDirectional(
            start: BorderSide(color: look.garden.sand, width: 2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 10, children: [
          Text(getTranslated('reply_by_seller', context) ?? '',
              style: textBold.copyWith(fontSize: 14, color: look.palette.text)),
          if (reply.createdAt case final day?)
            Text(DateConverter.compareDates(day),
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.7, color: look.palette.mutedText)),
        ]),
        const SizedBox(height: 4),
        _Words(reply.replyText ?? ''),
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
        trimLines: 4,
        textDirection: directionOf(words),
        textAlign: beginningOf(context),
        style: textRegular.copyWith(
            fontSize: 15, height: 1.7, color: palette.text),
        colorClickableText: palette.primary,
        trimCollapsedText: getTranslated('see_more', context) ?? '',
        trimExpandedText: getTranslated('see_less', context) ?? '');
  }
}
