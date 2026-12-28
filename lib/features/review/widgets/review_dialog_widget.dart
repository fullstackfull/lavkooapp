import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/domain/models/review_body.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

/// What a customer thinks of a thing they bought. It stands on a stage whose lamp burns brighter with every star it is given.
class ReviewDialog extends StatefulWidget {
  final String productID;
  final Function? callback;
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  final String orderId;
  const ReviewDialog(
      {super.key,
      required this.productID,
      required this.callback,
      required this.orderDetailsModel,
      required this.orderType,
      required this.orderId});

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  @override
  void initState() {
    Provider.of<ReviewController>(Get.context!, listen: false)
        .initReviewImage();
    loadData();
    super.initState();
  }

  final TextEditingController _controller = TextEditingController();

  /// How often it was sent without a star, and without a word.
  int _timesUnrated = 0;
  int _timesUnwritten = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    await Provider.of<ReviewController>(Get.context!, listen: false)
        .getOrderWiseReview(widget.productID, widget.orderId);
    if (Provider.of<ReviewController>(Get.context!, listen: false)
            .orderWiseReview !=
        null) {
      Provider.of<ReviewController>(Get.context!, listen: false).setRating(
          Provider.of<ReviewController>(Get.context!, listen: false)
              .orderWiseReview!
              .rating!);
      _controller.text =
          Provider.of<ReviewController>(Get.context!, listen: false)
                  .orderWiseReview
                  ?.comment ??
              '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final reviewController = context.watch<ReviewController>();
    final orderDetailsController = context.watch<OrderDetailsController>();
    final written = reviewController.orderWiseReview;
    final question = textBold.copyWith(fontSize: 16, color: palette.text);

    return LavkooSheet(
      title: getTranslated('rate_the_quality', context),
      action: Column(mainAxisSize: MainAxisSize.min, children: [
        OrderRefusal(switch (reviewController.errorText) {
          final trouble? when trouble.isNotEmpty => trouble,
          _ => null,
        }),
        CustomButton(
            isLoading: (orderDetailsController.orderDetails == null) ||
                reviewController.isLoading,
            buttonText: getTranslated('submit', context),
            onTap: () {
              if (reviewController.rating == 0) {
                setState(() => _timesUnrated++);
                reviewController
                    .setErrorText('${getTranslated('add_a_rating', context)}');
              } else if (_controller.text.isEmpty) {
                setState(() => _timesUnwritten++);
                reviewController.setErrorText(
                    '${getTranslated('write_a_review', context)}');
              } else if (isReviewUnchanged(reviewController)) {
                reviewController.setErrorText(
                    '${getTranslated('modify_review_before_resubmitting', context)}');
              } else {
                reviewController.setErrorText('');
                ReviewBody reviewBody = ReviewBody(
                    id: reviewController.orderWiseReview?.id.toString(),
                    productId: widget.productID,
                    orderId: widget.orderId,
                    rating: reviewController.rating.toString(),
                    comment: _controller.text.isEmpty ? '' : _controller.text);
                reviewController
                    .submitReview(reviewBody, reviewController.reviewImages,
                        reviewController.orderWiseReview != null)
                    .then((value) async {
                  if (value.isSuccess) {
                    await orderDetailsController
                        .getOrderDetails(widget.orderId);
                    if (context.mounted) {
                      Navigator.pop(context);
                      widget.callback!();
                      FocusScopeNode currentFocus = FocusScope.of(context);
                      if (!currentFocus.hasPrimaryFocus) {
                        currentFocus.unfocus();
                      }
                      _controller.clear();
                    }
                  } else {
                    reviewController.setErrorText(value.message);
                  }
                });
              }
            }),
      ]),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Judged(
            photo:
                widget.orderDetailsModel.productDetails?.thumbnailFullUrl?.path,
            taken: reviewController.rating,
            onTake: (stars) {
              reviewController.setErrorText('');
              reviewController.setRating(stars);
            },
            timesUnrated: _timesUnrated,
          ),
          const SizedBox(height: 14),
          OrderDetails(
              orderDetailsModel: widget.orderDetailsModel,
              orderType: widget.orderType),
          const SizedBox(height: 20),
          Text(getTranslated('have_thoughts_to_share', context)!,
              style: question),
          const SizedBox(height: 10),
          LavkooShake(
            refusals: _timesUnwritten,
            child: CustomTextFieldWidget(
                maxLines: 4,
                hintText: getTranslated('write_your_experience_here', context),
                controller: _controller,
                onChanged: (_) => reviewController.setErrorText(''),
                inputAction: TextInputAction.done),
          ),
          const SizedBox(height: 14),
          LavkooPictures(
            onAdd: () => reviewController.pickImage(false, fromReview: true),
            children: [
              for (final picture in written?.attachmentFullUrl ?? const [])
                TalkPicture(
                  onRemove: () => reviewController.deleteOrderWiseReviewImage(
                      written!.id!.toString(),
                      picture.key ?? '',
                      widget.productID,
                      widget.orderId),
                  child: CustomImageWidget(
                      image: '${picture.path}', fit: BoxFit.cover),
                ),
              for (final (index, picture)
                  in reviewController.reviewImages.indexed)
                TalkPicture(
                  onRemove: () =>
                      reviewController.removeImage(index, fromReview: true),
                  child: Image.file(File(picture.path), fit: BoxFit.cover),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const MediaGuidanceWidget(of: 'review_photo'),
        ]),
      ),
    );
  }

  bool isReviewUnchanged(ReviewController reviewController) {
    return reviewController.orderWiseReview?.rating ==
            reviewController.rating &&
        reviewController.orderWiseReview?.comment == _controller.text &&
        (reviewController.orderWiseReview?.attachmentFullUrl != null &&
            reviewController.reviewImages.isEmpty);
  }
}

/// The bought thing in its niche, and the stars under it. The light on it grows with them.
class _Judged extends StatelessWidget {
  const _Judged({
    required this.photo,
    required this.taken,
    required this.onTake,
    required this.timesUnrated,
  });

  final String? photo;
  final int taken;
  final ValueChanged<int> onTake;
  final int timesUnrated;

  static const Size _niche = Size(104, 126);
  static const double _unlit = .3;

  @override
  Widget build(BuildContext context) => LavkooFollow(
        to: _unlit + (1 - _unlit) * taken / 5,
        time: LavkooMotion.of(context).duration,
        builder: (context, light, _) => LavkooStage(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
          light: StageLight(
              floor: .62, spread: .5 + .3 * light, strength: light.clamp(0, 1)),
          child: Column(children: [
            LavkooNiche(
              width: _niche.width,
              height: _niche.height,
              child: CustomImageWidget(
                  image: photo ?? '', drawnWidth: _niche.width),
            ),
            const SizedBox(height: 12),
            LavkooShake(
              refusals: timesUnrated,
              child: LavkooStars(taken: taken, onTake: onTake),
            ),
          ]),
        ),
      );
}

/// What it is called, which of its kinds was bought, how many of it and for how much.
class OrderDetails extends StatelessWidget {
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  const OrderDetails(
      {super.key, required this.orderDetailsModel, required this.orderType});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);
    final variant = orderDetailsModel.variant ?? '';
    final name = orderDetailsModel.nameToRead;

    return Column(children: [
      LavkooEvenLines(Text(name,
          textAlign: TextAlign.center,
          textDirection: directionOf(name),
          style: textBold.copyWith(
              fontSize: 16, height: 1.45, color: palette.text))),
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        children: [
          if (variant.isNotEmpty)
            Text(
                '${getTranslated('variations', context)}: ${keptApart(variant)}',
                style: quiet),
          Text('${getTranslated('qty', context)}: ${orderDetailsModel.qty}',
              style: quiet),
        ],
      ),
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          Text('${getTranslated('price', context)}:', style: quiet),
          LavkooMoney(
              PriceConverter.convertOrderPrice(context, orderDetailsModel.price,
                  market: orderDetailsModel.order?.market),
              size: 19,
              color: palette.text),
          if (orderDetailsModel.discount! > 0)
            LavkooStatus(
                '${getTranslated('discount', context)} ${inOnePiece(PriceConverter.convertOrderPrice(context, orderDetailsModel.discount, market: orderDetailsModel.order?.market))}',
                tone: LavkooTone.good),
        ],
      ),
    ]);
  }
}
