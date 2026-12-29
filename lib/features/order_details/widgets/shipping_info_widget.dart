import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The company that carries the order, and the number it knows the parcel by.
class ShippingInfoWidget extends StatelessWidget {
  final OrderDetailsController? order;
  const ShippingInfoWidget({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final shipped = order!.orders!;
    final number = shipped.thirdPartyDeliveryTrackingId ?? '';
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);

    return LavkooPane(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        const LavkooStill(LavkooScene.van, size: 78),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(getTranslated('delivery_service_name', context)!,
                style: quiet),
            Text(shipped.deliveryServiceName ?? '',
                style: tajawalHeavy.copyWith(
                    fontSize: 17, height: 1.4, color: palette.text)),
            if (number.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(getTranslated('tracking_id', context)!, style: quiet),
              const SizedBox(height: 4),
              LavkooCode(number, size: 15),
            ],
          ]),
        ),
      ]),
    );
  }
}
