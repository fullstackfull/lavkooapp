import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/offline_payment_form.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:provider/provider.dart';

class OfflinePaymentScreen extends StatefulWidget {
  final double payableAmount;
  final Function callback;

  /// An order that is made on one page has one address, the one of its bill.
  final bool isOnOnePage;

  const OfflinePaymentScreen(
      {super.key,
      required this.payableAmount,
      required this.callback,
      this.isOnOnePage = false});

  @override
  State<OfflinePaymentScreen> createState() => _OfflinePaymentScreenState();
}

class _OfflinePaymentScreenState extends State<OfflinePaymentScreen> {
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
    final couponProvider = context.watch<CouponController>();

    return LavkooPage(
      title: getTranslated('offline_payment', context)!,
      keepsKeyboardOver: true,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: checkoutProvider.isLoading,
            onTap: () {
              if (offlineFormKey.currentState?.validate() ?? false) {
                String paymentNote = paymentController.text.trim();
                String orderNote =
                    checkoutProvider.orderNoteController.text.trim();
                String couponCode = couponProvider.discount != null &&
                        couponProvider.discount != 0
                    ? couponProvider.couponCode
                    : '';
                String couponCodeAmount = couponProvider.discount != null &&
                        couponProvider.discount != 0
                    ? couponProvider.discount.toString()
                    : '0';
                final bool needsABillAddress =
                    Provider.of<SplashController>(context, listen: false)
                            .configModel
                            ?.billingInputByCustomer ==
                        1;
                final String? missing = checkoutProvider.isDeliveryAddressGone
                    ? 'select_a_shipping_address'
                    : needsABillAddress && checkoutProvider.billAddress == null
                        ? 'select_a_billing_address'
                        : null;
                if (missing != null) {
                  showCustomSnackBarWidget(
                      getTranslated(missing, context), context,
                      snackBarType: SnackBarType.warning);
                  return;
                }
                final AddressModel? goesTo = widget.isOnOnePage
                    ? checkoutProvider.billAddress
                    : checkoutProvider.deliveryAddress;
                final String addressId = '${goesTo?.id ?? ''}';
                final String billingAddressId = needsABillAddress
                    ? '${checkoutProvider.billAddress?.id ?? ''}'
                    : '';

                checkoutProvider.placeOrder(
                  callback: widget.callback,
                  paymentNote: paymentNote,
                  addressID: addressId,
                  billingAddressId: billingAddressId,
                  orderNote: orderNote,
                  couponCode: couponCode,
                  couponAmount: couponCodeAmount,
                  isfOffline: true,
                );
              }
            },
            buttonText: getTranslated('proceed', context)),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: OfflinePaymentForm(
              amount:
                  PriceConverter.convertPrice(context, widget.payableAmount),
              chosen: checkoutProvider.offlineMethodSelectedIndex,
              onChoose: checkoutProvider.setOfflinePaymentMethodSelectedIndex,
              formKey: offlineFormKey,
              note: paymentController),
        ),
      ],
    );
  }
}
