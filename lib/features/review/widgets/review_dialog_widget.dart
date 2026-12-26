import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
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
      action: CustomButton(
          isLoading: (orderDetailsController.orderDetails == null) ||
              reviewController.isLoading,
          buttonText: getTranslated('submit', context),
          onTap: () {
            if (reviewController.rating == 0) {
              reviewController
                  .setErrorText('${getTranslated('add_a_rating', context)}');
            } else if (_controller.text.isEmpty) {
              reviewController
                  .setErrorText('${getTranslated('write_a_review', context)}');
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
                  await orderDetailsController.getOrderDetails(widget.orderId);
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          OrderDetails(
              orderDetailsModel: widget.orderDetailsModel,
              orderType: widget.orderType),
          const SizedBox(height: 18),
          LavkooStars(
              taken: reviewController.rating,
              onTake: reviewController.setRating),
          const SizedBox(height: 14),
          Text(getTranslated('have_thoughts_to_share', context)!,
              style: question),
          const SizedBox(height: 10),
          CustomTextFieldWidget(
              maxLines: 4,
              hintText: getTranslated('write_your_experience_here', context),
              controller: _controller,
              inputAction: TextInputAction.done),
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
          if (reviewController.errorText case final trouble?
              when trouble.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DoorTrouble(trouble)),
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

/// The bought thing a review is about.
class OrderDetails extends StatelessWidget {
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  const OrderDetails(
      {super.key, required this.orderDetailsModel, required this.orderType});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 13, height: 1.6, color: palette.mutedText);
    final variant = orderDetailsModel.variant ?? '';

    return LavkooAbout(
      picture: '${orderDetailsModel.productDetails?.thumbnailFullUrl?.path}',
      name: orderDetailsModel.productDetails?.name ?? '',
      facts: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('${getTranslated('price', context)}: ', style: quiet),
          Text(
              PriceConverter.convertOrderPrice(context, orderDetailsModel.price,
                  market: orderDetailsModel.order?.market),
              style: textBold.copyWith(fontSize: 14, color: palette.text)),
        ]),
        Text('${getTranslated('qty', context)}: ${orderDetailsModel.qty}',
            style: quiet),
        if (variant.isNotEmpty)
          Text('${getTranslated('variations', context)}: $variant',
              style: quiet),
      ],
      trailing: orderDetailsModel.discount! > 0
          ? LavkooStatus(
              PriceConverter.percentageCalculation(
                  context,
                  (orderDetailsModel.price! * orderDetailsModel.qty!),
                  orderDetailsModel.discount,
                  'amount'),
              tone: LavkooTone.good)
          : null,
    );
  }
}
