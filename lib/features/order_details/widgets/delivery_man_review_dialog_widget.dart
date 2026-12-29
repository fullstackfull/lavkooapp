import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

class DeliveryManReviewDialogWidget extends StatefulWidget {
  final Function? callback;
  final DeliveryManReview? existingDeliveryManReview;
  final String? orderId;
  final String? deliverymanAssignedAt;
  final DeliveryMan? deliveryMan;

  const DeliveryManReviewDialogWidget({
    super.key,
    this.callback,
    this.existingDeliveryManReview,
    this.orderId,
    this.deliverymanAssignedAt,
    this.deliveryMan,
  });

  @override
  State<DeliveryManReviewDialogWidget> createState() =>
      _DeliveryManReviewDialogWidgetState();
}

class _DeliveryManReviewDialogWidgetState
    extends State<DeliveryManReviewDialogWidget> {
  final TextEditingController _controller = TextEditingController();

  Future<void> _loadData() async {
    final reviewController =
        Provider.of<ReviewController>(Get.context!, listen: false);

    if (widget.existingDeliveryManReview != null) {
      reviewController.setRating(widget.existingDeliveryManReview?.rating ?? 0,
          isUpdate: false);
      _controller.text = widget.existingDeliveryManReview?.comment ?? '';
    }
  }

  @override
  void initState() {
    super.initState();

    _loadData();
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final reviewController = context.watch<ReviewController>();
    final orderDetailsController = context.watch<OrderDetailsController>();

    return LavkooSheet(
      title: getTranslated('rate_the_courier', context),
      action: CustomButton(
          isLoading: reviewController.isLoading,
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

              reviewController
                  .submitDeliveryManReview(
                      orderId: widget.orderId ?? '', comment: _controller.text)
                  .then((value) async {
                if (value.isSuccess) {
                  await orderDetailsController
                      .getOrderDetails(widget.orderId ?? '');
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
          LavkooAbout(
            isRound: true,
            picture: '${widget.deliveryMan?.imageFullUrl?.path}',
            name:
                '${widget.deliveryMan?.fName ?? ''} ${widget.deliveryMan?.lName ?? ''}'
                    .trim(),
            facts: [
              Text(getTranslated('delivery_man', context)!,
                  style: textRegular.copyWith(
                      fontSize: 13, height: 1.6, color: palette.mutedText)),
              if (DateTime.tryParse(widget.deliverymanAssignedAt ?? '')
                  case final day?)
                Text(
                    '${getTranslated('assign', context)!} ${DateConverter.estimatedDate(day.toLocal())}',
                    style: textRegular.copyWith(
                        fontSize: 13, height: 1.6, color: palette.mutedText)),
            ],
          ),
          const SizedBox(height: 18),
          LavkooStars(
              taken: reviewController.rating,
              onTake: reviewController.setRating),
          const SizedBox(height: 14),
          Text(getTranslated('how_was_the_delivery', context)!,
              style: textBold.copyWith(fontSize: 16, color: palette.text)),
          const SizedBox(height: 10),
          CustomTextFieldWidget(
              maxLines: 3,
              hintText: getTranslated('super_fast_delivery', context),
              controller: _controller,
              inputAction: TextInputAction.done),
          if (reviewController.errorText case final trouble?
              when trouble.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DoorTrouble(trouble)),
        ]),
      ),
    );
  }

  bool isReviewUnchanged(ReviewController reviewController) =>
      widget.existingDeliveryManReview != null &&
      widget.existingDeliveryManReview?.rating == reviewController.rating &&
      widget.existingDeliveryManReview?.comment == _controller.text;
}
