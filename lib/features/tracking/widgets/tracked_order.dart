import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/order/domain/models/order_amount.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order/widgets/order_shelf.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where the order stands in one word, when it is expected, and what is in it.
class TrackedOrder extends StatelessWidget {
  const TrackedOrder(
      {super.key,
      required this.status,
      required this.order,
      required this.lines});

  final String status;

  /// Told to its own customer alone, and not to one who only knows its number and telephone.
  final Orders? order;
  final List<OrderDetailsModel> lines;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final reached = OrderStage.reached(status);
    final expected = reached != null && reached < OrderStage.way.length
        ? DateTime.tryParse(order?.expectedDeliveryDate ?? '')
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
            child: Text(OrderStage.wordOf(context, status),
                style: tajawalBlack.copyWith(
                    fontSize: 28,
                    height: 1.3,
                    color: reached == null ? look.garden.back : palette.text)),
          ),
          const SizedBox(width: 12),
          LavkooFilled(OrderStage.fill(status), size: const Size.square(22)),
        ]),
        if (expected != null)
          Text(
              '${getTranslated('expected_arrival', context)}: ${DateConverter.dayOf(expected)}',
              style: textMedium.copyWith(
                  fontSize: 15, height: 1.55, color: palette.mutedText)),
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 16),
          _WhatIsInIt(lines, order: order),
        ],
      ],
    );
  }
}

class _WhatIsInIt extends StatelessWidget {
  const _WhatIsInIt(this.lines, {required this.order});

  final List<OrderDetailsModel> lines;
  final Orders? order;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPane(
      kind: PaneKind.inset,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 18, 12),
      onTap: order == null
          ? null
          : () => RouterHelper.getOrderDetailsScreenRoute(
              action: RouteAction.push, orderId: order!.id!),
      child: Row(children: [
        OrderThings([
          for (final line in lines)
            line.productDetails?.thumbnailFullUrl?.path ?? ''
        ]),
        const SizedBox(width: 14),
        Text(
            countOfPieces(context,
                lines.fold(0, (pieces, line) => pieces + (line.qty ?? 0))),
            style: textBold.copyWith(fontSize: 15, color: palette.text)),
        const SizedBox(width: 12),
        if (order case final order?)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: LavkooMoney(
                  PriceConverter.convertOrderPrice(context, order.amountToShow,
                      market: order.market),
                  size: 22),
            ),
          ),
      ]),
    );
  }
}
