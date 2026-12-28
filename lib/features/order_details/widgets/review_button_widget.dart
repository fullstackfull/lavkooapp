import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/review_reply_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/review/widgets/review_dialog_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer has said of a thing that came, or five unlit stars that ask for it.
class ReviewButtonWidget extends StatefulWidget {
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  final String orderId;
  final Function callback;
  final int index;

  const ReviewButtonWidget(
      {super.key,
      required this.orderDetailsModel,
      required this.orderType,
      required this.orderId,
      required this.callback,
      required this.index});

  @override
  State<ReviewButtonWidget> createState() => _ReviewButtonWidgetState();
}

class _ReviewButtonWidgetState extends State<ReviewButtonWidget> {
  Future<void> _open(OrderDetailsController orders) async {
    final reviews = context.read<ReviewController>();
    final isOpen = orders.orderDetails?[widget.index].isExpanded ?? false;
    reviews.removeData();
    await orders.setOrderReviewExpanded(widget.index, !isOpen);
    if (!isOpen) {
      await reviews.getOrderWiseReview(
          widget.orderDetailsModel.productId.toString(),
          widget.orderDetailsModel.orderId.toString(),
          showLoading: true);
    }
  }

  Future<void> _write(OrderDetailsController orders) async {
    if (orders.orderDetails?.elementAtOrNull(widget.index)?.isExpanded ??
        false) {
      await orders.setOrderReviewExpanded(widget.index, false);
    }
    Provider.of<ReviewController>(Get.context!, listen: false).removeData();
    showModalBottomSheet(
        context: Get.context!,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ReviewDialog(
            productID: widget.orderDetailsModel.productDetails!.id.toString(),
            orderId: widget.orderId,
            callback: widget.callback,
            orderDetailsModel: widget.orderDetailsModel,
            orderType: widget.orderType));
  }

  @override
  Widget build(BuildContext context) {
    final canReview = widget.orderDetailsModel.deliveryStatus == 'delivered' &&
        widget.orderType != "POS";
    if (!canReview) return const SizedBox.shrink();

    final orders = context.watch<OrderDetailsController>();
    if (widget.orderDetailsModel.reviewModel == null) {
      return _UnlitStars(onTap: () => _write(orders));
    }

    final motion = LavkooMotion.of(context);
    final isOpen =
        orders.orderDetails?.elementAtOrNull(widget.index)?.isExpanded ?? false;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _head(orders, motion, isOpen: isOpen),
      LavkooGrows(
        duration: motion.duration,
        curve: motion.curve,
        alignment: Alignment.topCenter,
        child: isOpen
            ? const WrittenReview()
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }

  Widget _head(OrderDetailsController orders, LavkooMotion motion,
      {required bool isOpen}) {
    final look = LavkooLook.of(context);

    return Row(children: [
      Icon(Icons.star_rounded, size: 22, color: look.garden.sand),
      const SizedBox(width: 6),
      Expanded(
        child: LavkooPress(
          onTap: () => _open(orders),
          child: SizedBox(
            height: 48,
            child: Row(children: [
              Text(getTranslated('my_review', context)!,
                  style: textBold.copyWith(
                      fontSize: 14, color: look.palette.text)),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: isOpen ? .5 : 0,
                duration: motion.duration,
                child: Icon(Icons.keyboard_arrow_down_rounded,
                    color: look.palette.mutedText),
              ),
            ]),
          ),
        ),
      ),
      TextButton(
        onPressed: () => _write(orders),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: Text(getTranslated('update_review', context)!,
            style: textBold.copyWith(fontSize: 14, color: look.palette.primary)),
      ),
    ]);
  }
}

class _UnlitStars extends StatelessWidget {
  const _UnlitStars({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: LavkooPress(
          onTap: onTap,
          outline: RoundOutline.all(24),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
                color: look.garden.fill,
                borderRadius: BorderRadius.circular(24)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(getTranslated('review_product', context)!,
                  style: textBold.copyWith(
                      fontSize: 14, color: look.palette.text)),
              const SizedBox(width: 12),
              for (var star = 0; star < 5; star++)
                Icon(Icons.star_outline_rounded,
                    size: 19, color: look.garden.sand),
            ]),
          ),
        ),
      ),
    );
  }
}
