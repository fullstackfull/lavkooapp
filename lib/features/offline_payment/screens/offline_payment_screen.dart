import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/offline_payment_form.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:provider/provider.dart';

class OfflinePaymentScreen extends StatefulWidget {
  final double payableAmount;
  final Function callback;
  const OfflinePaymentScreen(
      {super.key, required this.payableAmount, required this.callback});

  @override
  State<OfflinePaymentScreen> createState() => _OfflinePaymentScreenState();
}

class _OfflinePaymentScreenState extends State<OfflinePaymentScreen> {
  TextEditingController paymentController = TextEditingController();
  final GlobalKey<FormState> offlineFormKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final checkoutProvider = context.watch<CheckoutController>();
    final couponProvider = context.watch<CouponController>();
    final locationProvider = context.watch<AddressController>();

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
                String addressId = checkoutProvider.addressIndex != null
                    ? locationProvider
                        .addressList![checkoutProvider.addressIndex!].id
                        .toString()
                    : '';

                String billingAddressId = (Provider.of<SplashController>(
                                context,
                                listen: false)
                            .configModel!
                            .billingInputByCustomer ==
                        1)
                    ? !checkoutProvider.sameAsBilling
                        ? locationProvider
                            .addressList![checkoutProvider.billingAddressIndex!]
                            .id
                            .toString()
                        : locationProvider
                            .addressList![checkoutProvider.addressIndex!].id
                            .toString()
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
