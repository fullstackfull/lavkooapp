import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_request_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_details_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_thing.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One bought thing in the sheet that asks what goes back, with the way to its request or to what became of it.
class RefundProductWidget extends StatelessWidget {
  const RefundProductWidget(this.line, {super.key, required this.orderType});

  final OrderDetailsModel line;
  final String? orderType;

  @override
  Widget build(BuildContext context) {
    final canAsk = _canAsk(context);
    // Also where the order was opened by a message and not from the list of the orders.
    final hasAsked = (line.refundReq ?? 0) != 0 && orderType != 'POS';
    final product = line.productDetails;
    final refusal = context.select<RefundController, String?>(
        (refunds) => refunds.refusalOf(line.id));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: RefundedThing(
        line,
        onPhotoTap: product?.id == null
            ? null
            : () => RouterHelper.getProductDetailsRoute(
                action: RouteAction.push,
                productId: product!.id!,
                slug: product.slug),
        below: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: LavkooMoney(
                    PriceConverter.convertOrderPrice(context, line.price,
                        market: line.order?.market),
                    size: 18),
              ),
            ),
            if (canAsk || hasAsked) ...[
              const SizedBox(width: 10),
              _Way(line, isRequest: canAsk),
            ],
          ]),
          if (canAsk && refusal != null) _Refusal(refusal),
        ]),
      ),
    );
  }

  bool _canAsk(BuildContext context) {
    final days =
        context.read<SplashController>().configModel?.refundDayLimit ?? 0;
    final since = DateTime.tryParse(line.refundStartedAt ?? '');

    return line.order?.status == 'delivered' &&
        line.refundReq == 0 &&
        orderType != 'POS' &&
        days != 0 &&
        since != null &&
        since.difference(DateTime.now()).inDays.abs() <= days;
  }
}

/// Why the shop takes no request for this one, under the button that asked.
class _Refusal extends StatelessWidget {
  const _Refusal(this.sentence);

  final String sentence;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: look.garden.warningFill, borderRadius: look.innerCorners),
        child: Text(sentence,
            style: textMedium.copyWith(
                fontSize: 14, height: 1.45, color: look.palette.warning)),
      ),
    );
  }
}

class _Way extends StatelessWidget {
  const _Way(this.line, {required this.isRequest});

  final OrderDetailsModel line;

  /// Else to what became of the request.
  final bool isRequest;

  Future<void> _go(BuildContext context, RefundController refunds) async {
    context.read<ReviewController>().removeData();
    refunds.removeRefundDetails();
    if (isRequest) {
      final answer = await refunds.getRefundReqInfo(line.id);
      if (!context.mounted) return;
      if (answer.response == null) ApiChecker.checkApi(answer);
      if (answer.response?.statusCode != 200) return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => isRequest
            ? RefundRequestWidget(line: line)
            : RefundDetailsWidget(line: line),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Consumer<RefundController>(
        builder: (context, refunds, _) {
          final isAsked =
              refunds.isRefund && line.id == refunds.getSelectedOrderDetailsId;

          return SizedBox(
            width: 142,
            child: LavkooButton(
              look: LavkooLook.of(context),
              height: 44,
              fontSize: 14.5,
              isQuiet: !isRequest,
              stage: isAsked ? ButtonStage.working : ButtonStage.ready,
              label: getTranslated(
                  isRequest ? 'req_refund' : 'view_refund', context)!,
              onTap: isAsked ? null : () => _go(context, refunds),
            ),
          );
        },
      );
}
