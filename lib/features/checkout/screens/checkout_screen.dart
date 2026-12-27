import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/checkout_condition_checkbox.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_place_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/storefront/checkout_sale_gate.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';
import 'package:syriapharmacy/helper/cart_healper.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/amount_widget.dart';
import 'package:syriapharmacy/common/basewidget/animated_custom_dialog_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/choose_payment_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/coupon_apply_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/customs_duty_amount_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_tax_note_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/wallet_payment_widget.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartModel> cartList;
  final bool fromProductDetails;
  final double totalOrderAmount;
  final double shippingFee;
  final double discount;
  final double tax;
  final int? sellerId;
  final bool onlyDigital;
  final bool hasPhysical;
  final int quantity;

  const CheckoutScreen(
      {super.key,
      required this.cartList,
      this.fromProductDetails = false,
      required this.discount,
      required this.tax,
      required this.totalOrderAmount,
      required this.shippingFee,
      this.sellerId,
      this.onlyDigital = false,
      required this.quantity,
      required this.hasPhysical});

  @override
  CheckoutScreenState createState() => CheckoutScreenState();
}

class CheckoutScreenState extends State<CheckoutScreen> {
  final GlobalKey _scaffoldKey = GlobalKey();
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> passwordFormKey = GlobalKey<FormState>();

  final FocusNode _orderNoteNode = FocusNode();
  double _order = 0;
  double _tax = 0;
  late bool _billingAddress;
  double? _couponDiscount;
  double? _referralDiscount;

  double get _payableAmount =>
      _order +
      widget.shippingFee -
      (_referralDiscount ?? 0) -
      widget.discount -
      (_couponDiscount ?? 0) +
      _tax;

  DebounceHelper debounceHelper = DebounceHelper(milliseconds: 500);
  SplashController splashController =
      Provider.of<SplashController>(Get.context!, listen: false);

  @override
  void initState() {
    super.initState();
    Provider.of<AddressController>(context, listen: false).getAddressList();
    Provider.of<CheckoutController>(context, listen: false)
        .getReferralAmount('0');
    Provider.of<CouponController>(context, listen: false)
        .removePrevCouponData();
    Provider.of<CartController>(context, listen: false).getCartData(context);
    Provider.of<CheckoutController>(context, listen: false)
        .resetPaymentMethod();
    // The payment list comes from the admin panel and the app caches the config, so it is re-read here.
    // Without this, a gateway switched off in the admin panel keeps appearing on the payment sheet
    // until the cache happens to expire, and the customer picks a method the server will refuse.
    splashController.refreshPaymentMethods();
    Provider.of<ShippingController>(context, listen: false)
        .getChosenShippingMethod(context);
    if (splashController.configModel != null &&
        splashController.configModel!.offlinePayment != null) {
      Provider.of<CheckoutController>(context, listen: false)
          .getOfflinePaymentList();
    }

    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<CouponController>(context, listen: false)
          .getAvailableCouponList();
      // The wallet is one of the ways to pay, and what is in it is asked for here: the customer may have come straight from signing in.
      Provider.of<ProfileController>(context, listen: false).getUserInfo();
    }

    if (Provider.of<CheckoutController>(context, listen: false).isAcceptTerms) {
      Provider.of<CheckoutController>(context, listen: false)
          .toggleTermsCheck(isUpdate: false);
    }

    _billingAddress = Provider.of<SplashController>(Get.context!, listen: false)
            .configModel!
            .billingInputByCustomer ==
        1;
    Provider.of<CheckoutController>(context, listen: false).clearData();

    if (splashController.configModel?.systemTaxIncludeStatus != 1) {
      _tax = widget.tax;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _orderNoteNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _order = widget.totalOrderAmount + widget.discount;
    final cartProvider = Provider.of<CartController>(context);
    final couponProvider = Provider.of<CouponController>(context);
    final orderProvider = Provider.of<CheckoutController>(context);
    final locationProvider = Provider.of<AddressController>(context);
    final profileProvider = Provider.of<ProfileController>(context);
    final authProvider = Provider.of<AuthController>(context);
    final CheckoutSaleGate saleGate =
        Provider.of<StorefrontController>(context).saleGate;
    if (splashController.configModel?.systemTaxIncludeStatus != 1) {
      _tax = CartHelper().calculateVatTax(cartProvider.cartList);
    }
    _couponDiscount = couponProvider.discount ?? 0;
    _referralDiscount = orderProvider.referralAmount?.amount ?? 0;

    final palette = LavkooLook.of(context).palette;
    final isTaxInside =
        splashController.configModel?.systemTaxIncludeStatus == 1;
    String money(double? amount) =>
        PriceConverter.convertPrice(context, amount);

    Future<void> onProceed() async {
      if (orderProvider.addressIndex == null && widget.hasPhysical) {
        RouterHelper.getSavedAddressListRoute(
            fromGuest: !Provider.of<AuthController>(context, listen: false)
                .isLoggedIn());
        showCustomSnackBarWidget(
            getTranslated('select_a_shipping_address', context), Get.context!,
            snackBarType: SnackBarType.warning);
      } else if (orderProvider.deliveryAddressRefusal != null) {
        // The order is not attempted to an address this storefront cannot be sent a parcel at (J-14).
        // The server refuses it anyway; stopping it here is what tells the customer which address is the
        // problem instead of letting the refusal arrive after the payment method and the coupon.
        showCustomSnackBarWidget(
            orderProvider.deliveryAddressRefusal, Get.context!,
            snackBarType: SnackBarType.error);
      } else if ((orderProvider.billingAddressIndex == null &&
          !widget.hasPhysical &&
          !_billingAddress)) {
        showCustomSnackBarWidget(
            getTranslated(
                'you_cant_place_order_of_digital_product_without_billing_address',
                context),
            Get.context!,
            snackBarType: SnackBarType.warning);
      } else if ((orderProvider.billingAddressIndex == null &&
              !widget.hasPhysical &&
              !orderProvider.sameAsBilling &&
              _billingAddress) ||
          (orderProvider.billingAddressIndex == null &&
              _billingAddress &&
              !orderProvider.sameAsBilling)) {
        RouterHelper.getSavedBillingAddressListRoute(
            fromGuest: !Provider.of<AuthController>(context, listen: false)
                .isLoggedIn());
        showCustomSnackBarWidget(
            getTranslated('select_a_billing_address', context), Get.context!,
            snackBarType: SnackBarType.warning);
      } else {
        if (!orderProvider.isCheckCreateAccount ||
            (orderProvider.isCheckCreateAccount &&
                (passwordFormKey.currentState?.validate() ?? false))) {
          String orderNote = orderProvider.orderNoteController.text.trim();
          String couponCode =
              couponProvider.discount != null && couponProvider.discount != 0
                  ? couponProvider.couponCode
                  : '';
          String couponCodeAmount =
              couponProvider.discount != null && couponProvider.discount != 0
                  ? couponProvider.discount.toString()
                  : '0';

          String addressId = orderProvider.addressIndex != null
              ? locationProvider.addressList![orderProvider.addressIndex!].id
                  .toString()
              : '';

          String billingAddressId = (_billingAddress)
              ? !orderProvider.sameAsBilling
                  ? locationProvider
                      .addressList![orderProvider.billingAddressIndex!].id
                      .toString()
                  : locationProvider
                      .addressList![orderProvider.addressIndex!].id
                      .toString()
              : '';

          if (orderProvider.paymentMethodIndex != -1) {
            orderProvider.digitalPaymentPlaceOrder(
                orderNote: orderNote,
                customerId: Provider.of<AuthController>(context, listen: false)
                        .isLoggedIn()
                    ? profileProvider.userInfoModel?.id.toString()
                    : Provider.of<AuthController>(context, listen: false)
                        .getGuestToken(),
                addressId: addressId,
                billingAddressId: billingAddressId,
                couponCode: couponCode,
                couponDiscount: couponCodeAmount,
                paymentMethod: orderProvider.selectedDigitalPaymentMethodName);
          } else if (orderProvider.isCODChecked && !widget.onlyDigital) {
            orderProvider.placeOrder(
                callback: _callback,
                addressID: addressId,
                couponCode: couponCode,
                couponAmount: couponCodeAmount,
                billingAddressId: billingAddressId,
                orderNote: orderNote);
          } else if (orderProvider.isOfflineChecked) {
            // Navigator.of(context).push(MaterialPageRoute(builder: (_)=> OfflinePaymentScreen(payableAmount: _order + widget.shippingFee - widget.discount - (_referralDiscount ?? 0) - _couponDiscount! + _tax, callback: _callback)));
            RouterHelper.getOfflinePaymentScreen(
                payableAmount: (_order +
                    widget.shippingFee -
                    widget.discount -
                    (_referralDiscount ?? 0) -
                    _couponDiscount! +
                    _tax),
                callback: _callback);
          } else if (orderProvider.isWalletChecked) {
            showAnimatedDialog(
                context,
                WalletPaymentWidget(
                    currentBalance: profileProvider.balance ?? 0,
                    orderAmount: _order +
                        widget.shippingFee -
                        widget.discount -
                        (_referralDiscount ?? 0) -
                        _couponDiscount! +
                        _tax,
                    onTap: () {
                      if ((profileProvider.balance ?? 0) <
                          (_order +
                              widget.shippingFee -
                              widget.discount -
                              (_referralDiscount ?? 0) -
                              _couponDiscount! +
                              _tax)) {
                        showCustomSnackBarWidget(
                            getTranslated('insufficient_balance', context),
                            context,
                            snackBarType: SnackBarType.warning);
                      } else {
                        Navigator.pop(context);
                        orderProvider.placeOrder(
                            callback: _callback,
                            wallet: true,
                            addressID: addressId,
                            couponCode: couponCode,
                            couponAmount: couponCodeAmount,
                            billingAddressId: billingAddressId,
                            orderNote: orderNote);
                      }
                    }),
                dismissible: false,
                willFlip: true);
          } else {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (c) {
                return PaymentMethodBottomSheetWidget(
                    onlyDigital: widget.onlyDigital,
                    payableAmount: _payableAmount);
              },
            );
          }
        }
      }
    }

    return LavkooPage(
      key: _scaffoldKey,
      screen: 'shop-checkout',
      title: getTranslated('checkout', context)!,
      bottom: LavkooActionBar(
        summary: Column(children: [
          if (saleGate.showsBrowseOnlyNotice) ...[
            const StorefrontBrowseOnlyNotice(),
            const SizedBox(height: 8),
          ],
          const CheckoutConditionCheckBox(),
        ]),
        child: Row(children: [
          Expanded(
            child: Text.rich(TextSpan(
                text: '${getTranslated('total_price', context)}\n',
                style: textRegular.copyWith(
                    fontSize: 12.5, height: 1.4, color: palette.mutedText),
                children: [
                  TextSpan(
                      text: money(_payableAmount),
                      style: tajawalBlack.copyWith(
                          fontSize: 19, color: palette.text)),
                ])),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CustomButton(
                isLoading: orderProvider.isLoading,
                onTap: !saleGate.permits(
                        otherwiseEnabled: !orderProvider.isLoading &&
                            orderProvider.isAcceptTerms)
                    ? null
                    : onProceed,
                buttonText: '${getTranslated('proceed', context)}'),
          ),
        ]),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Column(children: [
            ShippingDetailsWidget(
                hasPhysical: widget.hasPhysical,
                billingAddress: _billingAddress,
                passwordFormKey: passwordFormKey),
            ChoosePaymentWidget(
                onlyDigital: widget.onlyDigital,
                payableAmount: () => _payableAmount),
            if (authProvider.isLoggedIn())
              CouponApplyWidget(
                  couponController: _controller, orderAmount: _order),
            LavkooPanel(
              title: getTranslated('order_summary', context),
              trailing: Text(countOfItems(context, widget.quantity),
                  style: textRegular.copyWith(
                      fontSize: 13, color: palette.mutedText)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AmountWidget(
                        title: getTranslated('sub_total', context),
                        amount: money(_order)),
                    AmountWidget(
                        title: getTranslated('shipping_fee', context),
                        amount: money(widget.shippingFee)),
                    // What the shop quotes for customs duty, right after the shipping it is charged beside (H1-09).
                    // Nothing at all for a basket that crosses no border, and nothing a shop with duty off: the
                    // controller leaves it null and this draws no row.
                    const CustomsDutyAmountWidget(),
                    if (widget.discount != 0)
                      AmountWidget(
                          title: getTranslated('discount', context),
                          amount: money(widget.discount)),
                    if (_couponDiscount != 0)
                      AmountWidget(
                          title: getTranslated('coupon_voucher', context),
                          amount: money(_couponDiscount)),
                    if (!isTaxInside)
                      AmountWidget(
                          title: getTranslated('tax', context),
                          amount: money(_tax)),
                    // The name of that tax, on an order that crosses a border; the controller holds null for every other one (H-189).
                    const OrderTaxNoteWidget(),
                    if ((_referralDiscount ?? 0) > 0)
                      AmountWidget(
                          title: getTranslated('referral_discount', context),
                          amount: money(_referralDiscount)),
                    Divider(height: 20, color: palette.border),
                    AmountWidget(
                        isTitleBlack: true,
                        title:
                            '${getTranslated('total_payable', context)} ${isTaxInside ? getTranslated('inc_vat_tax', context) : ''}',
                        amount: money(_payableAmount)),
                  ]),
            ),
            LavkooPanel(
              title: getTranslated('order_note', context),
              child: CustomTextFieldWidget(
                  hintText: getTranslated('enter_note', context),
                  inputType: TextInputType.multiline,
                  inputAction: TextInputAction.done,
                  maxLines: 3,
                  focusNode: _orderNoteNode,
                  controller: orderProvider.orderNoteController),
            ),
          ]),
        ),
      ],
    );
  }

  void _callback(bool isSuccess, String message, String orderID,
      bool createAccount) async {
    if (isSuccess) {
      // ✅ Meta Tracking: Purchase event
      String? orderId = Provider.of<CheckoutController>(context, listen: false)
          .getFirstOrderId(orderID);
      if (orderId != null) {
        MetaTrackingService().logPurchase(
          orderId: orderId,
          amount: widget.totalOrderAmount +
              widget.shippingFee -
              widget.discount +
              widget.tax,
          currency: PriceConverter.analyticsCurrencyCode(context),
          items: widget.cartList
              .map((cart) => {
                    'product_id': cart.productId?.toString(),
                    'product_name': cart.name,
                    'quantity': cart.quantity,
                    'price': cart.price,
                  })
              .toList(),
        );
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        bool isLoggedIn =
            Provider.of<AuthController>(context, listen: false).isLoggedIn();

        if (isLoggedIn && orderId != null) {
          RouterHelper.getOrderScreenRoute(
              isBackButtonExist: true,
              action: RouteAction.push,
              fromPlaceOrder: true);
        } else {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushReplacement, page: 'home');
        }

        Future.delayed(Duration(milliseconds: 300), () {
          showModalBottomSheet(
            isDismissible: false,
            enableDrag: false,
            context: Get.context!,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) {
              return Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: OrderPlaceBottomSheetWidget(
                  orderID: orderID,
                  icon: Icons.check,
                  title: getTranslated(
                    createAccount
                        ? 'order_placed_Account_Created'
                        : 'order_placed',
                    Get.context!,
                  ),
                  description: getTranslated('your_order_placed', Get.context!),
                  isFailed: false,
                ),
              );
            },
          );
        });
      });
    } else {
      showCustomSnackBarWidget(message, context,
          snackBarType: SnackBarType.error);
    }
  }
}
