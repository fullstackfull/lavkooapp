import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The code that opens the parcel at the door: a ticket, spent once the order has arrived or ended.
class OrderCodeTicket extends StatelessWidget {
  const OrderCodeTicket({super.key, required this.code, required this.status});

  final String code;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final reached = OrderStage.reached(status);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: LavkooTicket(
        worthShare: .4,
        isSpent: reached == null || reached == OrderStage.way.length,
        worth: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(code,
                textDirection: TextDirection.ltr,
                style: look.figure(27).copyWith(letterSpacing: 3)),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(getTranslated('order_verification_code', context)!,
                style: tajawalHeavy.copyWith(
                    fontSize: 15, height: 1.4, color: look.palette.text)),
            Text(getTranslated('give_the_code_to_the_courier', context)!,
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.45, color: look.palette.mutedText)),
          ],
        ),
      ),
    );
  }
}
