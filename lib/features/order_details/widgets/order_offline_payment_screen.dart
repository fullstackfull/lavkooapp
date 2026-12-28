import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/offline_payment_form.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class OrderOfflinePaymentScreen extends StatefulWidget {
  final double payableAmount;
  final String orderId;
  final Function callback;
  const OrderOfflinePaymentScreen(
      {super.key,
      required this.payableAmount,
      required this.callback,
      required this.orderId});

  @override
  State<OrderOfflinePaymentScreen> createState() =>
      _OrderOfflinePaymentScreenState();
}

class _OrderOfflinePaymentScreenState extends State<OrderOfflinePaymentScreen> {
  TextEditingController paymentController = TextEditingController();
  final GlobalKey<FormState> offlineFormKey = GlobalKey<FormState>();

  @override
  void dispose() {
    paymentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkoutProvider = context.watch<CheckoutController>();
    final orderDetailsController = context.watch<OrderDetailsController>();

    return LavkooPage(
      title: getTranslated('offline_payment', context)!,
      keepsKeyboardOver: true,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: orderDetailsController.isLoading,
            onTap: () {
              if (offlineFormKey.currentState?.validate() ?? false) {
                orderDetailsController.duePaymentByOfflinePayment(
                    int.parse(widget.orderId),
                    'offline_payment',
                    paymentController.text,
                    checkoutProvider.offlineMethodSelectedId.toString(),
                    written: {
                      for (final (index, name)
                          in checkoutProvider.keyList.indexed)
                        '$name': checkoutProvider
                            .inputFieldControllerList[index].text
                            .trim(),
                    }).then((value) {
                  if (value.isSuccess) {
                    Navigator.pop(Get.context!);
                  }
                });
              }
            },
            buttonText: getTranslated('send_transfer', context)),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: OfflinePaymentForm(
              amount: PriceConverter.convertOrderPrice(
                  context, widget.payableAmount,
                  market: orderDetailsController.orders?.market),
              chosen: checkoutProvider.offlineMethodSelectedIndex,
              onChoose: checkoutProvider.setOfflinePaymentMethodSelectedIndex,
              formKey: offlineFormKey,
              note: paymentController),
        ),
      ],
    );
  }
}
