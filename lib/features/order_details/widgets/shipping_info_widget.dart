import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class ShippingInfoWidget extends StatelessWidget {
  final OrderDetailsController? order;
  const ShippingInfoWidget({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    final shipped = order!.orders!;

    return LavkooPanel(
      title: getTranslated('shipping_info', context),
      icon: Icons.local_shipping_outlined,
      child: Column(children: [
        LavkooFact('${getTranslated('delivery_service_name', context)}',
            shipped.deliveryServiceName ?? ''),
        LavkooFact('${getTranslated('tracking_id', context)}',
            shipped.thirdPartyDeliveryTrackingId ?? ''),
      ]),
    );
  }
}
