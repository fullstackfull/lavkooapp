import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/refund_product_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Which of the bought things is to go back.
class RefundProductBottomSheetWidget extends StatelessWidget {
  const RefundProductBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderDetailsController>();

    return LavkooSheet(
      scene: LavkooScene.parcelOpen,
      title: getTranslated('choose_the_item', context),
      rows: [
        for (final line in orders.orderDetails ?? const <OrderDetailsModel>[])
          RefundProductWidget(line, orderType: orders.orders?.orderType),
      ],
    );
  }
}
