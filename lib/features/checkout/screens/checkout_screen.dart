import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_pay_line.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/domain/models/email_asked.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/placed_order.dart';
import 'package:syriapharmacy/features/checkout/widgets/email_of_the_customer.dart';
import 'package:syriapharmacy/features/checkout/widgets/address_in_the_page.dart';
import 'package:syriapharmacy/features/checkout/widgets/checkout_condition_checkbox.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/identities/widgets/way_back_to_the_small_shop.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/storefront/checkout_sale_gate.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';
import 'package:syriapharmacy/helper/cart_healper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/choose_payment_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/coupon_apply_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/customs_duty_amount_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/how_it_is_brought.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_tax_note_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/wallet_payment_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/ways_to_pay.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

import '../../../services/meta_tracking_service.dart';
import 'package:syriapharmacy/features/parcels/notice_of_parcels.dart';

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
  final TextEditingController _couponField = TextEditingController();
  final GlobalKey<FormState> passwordFormKey = GlobalKey<FormState>();
  final GlobalKey<AddressInThePageState> _address =
      GlobalKey<AddressInThePageState>();
  final GlobalKey _waysToPay = GlobalKey();
  final GlobalKey _email = GlobalKey();

  /// Whether the address is written and the way to pay is chosen in this very page. It stays what it was when the page opened, whatever the
  /// shop says meanwhile.
  late final bool _isOnOnePage;

  /// The note a customer who pays at the door wants change for, where that is asked in this page.
  final TextEditingController _change = TextEditingController();

  /// The customer has pressed the button before a way to pay was chosen.
  bool _hasAskedWithoutPayment = false;
  int _timesNotAgreed = 0;

  /// What was written is being kept, or the basket is read once more before it is ordered.
  bool _isLookingAgain = false;

  double _order = 0;
  double _tax = 0;
  late bool _billingAddress;
  double _couponDiscount = 0;
  double _referralDiscount = 0;

  /// The order is through. What it came to stays as it was while the page goes: the basket behind it is empty by then.
  bool _isTaken = false;
  late final CouponController _coupon;

  /// The basket as it was known when the page opened, until the shop has told it again.
  late final List<CartModel> _knownBefore;

  double get _payableAmount =>
      _order +
      widget.shippingFee -
      _referralDiscount -
      widget.discount -
      _couponDiscount +
      _tax;

  SplashController splashController =
      Provider.of<SplashController>(Get.context!, listen: false);

  /// What the shop was asked about last: the address, the sum, the coupon and the money.
  (int?, double, String, String?)? _askedFor;

  bool get _isTaxInside =>
      splashController.configModel?.systemTaxIncludeStatus == 1;

  bool get _isGuest =>
      !Provider.of<AuthController>(context, listen: false).isLoggedIn();

  @override
  void initState() {
    super.initState();
    AnalyticsReporter.checkoutOpened();
    final checkout = Provider.of<CheckoutController>(context, listen: false);
    _knownBefore = Provider.of<CartController>(context, listen: false).cartList;
    Provider.of<AddressController>(context, listen: false).getAddressList();
    // The coupon of the basket holds here as well.
    final coupon =
        _coupon = Provider.of<CouponController>(context, listen: false);
    if (coupon.isApplied) {
      coupon.askAgain();
    } else {
      checkout.getReferralAmount('0');
      Provider.of<CartController>(context, listen: false)
          .getCartData(context, reload: false);
    }
    checkout.resetPaymentMethod();
    _isOnOnePage = splashController.configModel?.capabilities
            .has(Capabilities.orderOnOnePage) ??
        false;
    if (_isOnOnePage &&
        WaysToPay.takesCash(splashController.configModel,
            onlyDigital: widget.onlyDigital)) {
      checkout.setOfflineChecked('cod', notify: false);
    }
    // The payment list comes from the admin panel and the app caches the config, so it is re-read here.
    // Without this, a gateway switched off in the admin panel keeps appearing on the payment sheet
    // until the cache happens to expire, and the customer picks a method the server will refuse.
    splashController.refreshPaymentMethods().then((_) {
      if (!mounted) return;
      _askedFor = null;
      checkout.keepWhatWasChosen();
    });
    Provider.of<ShippingController>(context, listen: false)
        .getChosenShippingMethod(context);
    if (splashController.configModel?.offlinePayment != null) {
      checkout.getOfflinePaymentList();
    }

    if (!_isGuest) {
      coupon.getAvailableCouponList();
      // The wallet is one of the ways to pay, and what is in it is asked for here: the customer may have come straight from signing in.
      Provider.of<ProfileController>(context, listen: false).getUserInfo();
    }

    if (checkout.isAcceptTerms) {
      checkout.toggleTermsCheck(isUpdate: false);
    }

    _billingAddress = _isOnOnePage ||
        splashController.configModel!.billingInputByCustomer == 1;
    checkout.clearData();

    if (!_isTaxInside) {
      _tax = widget.tax;
    }
  }

  @override
  void dispose() {
    AnalyticsReporter.checkoutClosed();
    if (_isTaken) _coupon.removePrevCouponData();
    _couponField.dispose();
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartController>(context);
    final checkout = Provider.of<CheckoutController>(context);
    final CheckoutSaleGate saleGate =
        Provider.of<StorefrontController>(context).saleGate;
    final coupon = Provider.of<CouponController>(context);
    final isAnother = !_isTaken && _isAnotherBasket(cart, checkout);
    if (!_isTaken && !isAnother) _reckon(cart, checkout, coupon);
    final isGuest = !Provider.of<AuthController>(context).isLoggedIn();
    _askWhereItChanged(checkout, cart, coupon);

    return LavkooPage(
      screen: 'shop-checkout',
      title: getTranslated('checkout', context)!,
      bottom: isAnother
          ? const _BackToTheBasket()
          : LavkooActionBar(
              summary: Column(children: [
                if (saleGate.showsBrowseOnlyNotice) ...[
                  const StorefrontBrowseOnlyNotice(),
                  const SizedBox(height: 8),
                ],
                CheckoutConditionCheckBox(timesTried: _timesNotAgreed),
              ]),
              child: LavkooPayLine(
                total: _payableAmount,
                isAsking: cart.isAsking,
                // The button stays shut until the terms are agreed to; a touch on it meanwhile brings the customer to them.
                button: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: saleGate.permits(
                          otherwiseEnabled:
                              !checkout.isLoading && !checkout.isAcceptTerms)
                      ? () => setState(() => _timesNotAgreed++)
                      : null,
                  child: CustomButton(
                      isLoading: checkout.isLoading || _isLookingAgain,
                      onTap: !saleGate.permits(
                              otherwiseEnabled:
                                  !checkout.isLoading && checkout.isAcceptTerms)
                          ? null
                          : _proceed,
                      buttonText: '${getTranslated('proceed', context)}'),
                ),
              ),
            ),
      slivers: [
        SliverToBoxAdapter(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const WayBackToTheSmallShop(),
            if (_isOnOnePage) ...[
              AddressInThePage(
                  key: _address,
                  hasPhysical: widget.hasPhysical,
                  products: widget.cartList,
                  passwordFormKey: passwordFormKey),
              HowItIsBrought(basket: widget.cartList),
              _waysToPayHere(checkout),
            ] else ...[
              ShippingDetailsWidget(
                  hasPhysical: widget.hasPhysical,
                  billingAddress: _billingAddress,
                  products: widget.cartList,
                  passwordFormKey: passwordFormKey),
              HowItIsBrought(basket: widget.cartList),
              ChoosePaymentWidget(
                  onlyDigital: widget.onlyDigital,
                  isMissing: _hasAskedWithoutPayment && !_hasPayment(checkout),
                  payableAmount: () => _payableAmount),
            ],
            EmailOfTheCustomer(_emailAsked(checkout),
                key: _email, way: checkout.chosenWay),
            if (!isGuest)
              CouponApplyWidget(
                  couponController: _couponField, orderAmount: _order),
            LavkooFold(
              title: getTranslated('order_note', context)!,
              child: CustomTextFieldWidget(
                  hintText: getTranslated('enter_note', context),
                  inputType: TextInputType.multiline,
                  inputAction: TextInputAction.done,
                  maxLines: 3,
                  controller: checkout.orderNoteController),
            ),
            _receipt(),
            const NoticeOfParcels(),
          ]),
        ),
      ],
    );
  }

  /// How it may be paid hangs on where it goes, what it comes to, its coupon and the money it is paid in: a change of one of them is a new question.
  void _askWhereItChanged(CheckoutController checkout, CartController cart,
      CouponController coupon) {
    if (cart.cartLoading || checkout.isLoading) return;
    final now = (
      (checkout.deliveryAddress ?? checkout.billAddress)?.id,
      _payableAmount,
      coupon.isApplied ? coupon.couponCode : '',
      PriceConverter.currencyCodeToSend(context),
    );
    if (now == _askedFor) return;
    _askedFor = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      checkout.askHowToPay();
      if (widget.hasPhysical) {
        checkout.askHowItIsBrought(basket: widget.cartList.map((CartModel line) => '${line.id}x${line.quantity}').join(','));
      }
    });
  }

  Widget _waysToPayHere(CheckoutController checkout) {
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context)!;

    return Column(
        key: _waysToPay,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LavkooHeading(words('choose_payment_method')),
          if (_hasAskedWithoutPayment && !_hasPayment(checkout))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Semantics(
                liveRegion: true,
                child: Text(words('needed_for_the_order'),
                    style: textMedium.copyWith(
                        fontSize: 14, height: 1.5, color: palette.warning)),
              ),
            ),
          WaysToPay(
              onlyDigital: widget.onlyDigital,
              payableAmount: _payableAmount,
              change: _change,
              saysTheAmount: false,
              whenNone: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Text(words('no_payment_method_available_right_now'),
                    style: textRegular.copyWith(
                        fontSize: 14, height: 1.5, color: palette.mutedText)),
              )),
          const SizedBox(height: 8),
        ]);
  }

  /// The shop orders what is in the basket. Where that was changed meanwhile, on another device for instance, it is no longer what this page
  /// tells the sum of.
  bool _isAnotherBasket(CartController cart, CheckoutController checkout) {
    if (widget.cartList.isEmpty ||
        checkout.isLoading ||
        cart.cartLoading ||
        identical(cart.cartList, _knownBefore)) {
      return false;
    }
    return !mapEquals({
      for (final line in widget.cartList) line.id: _toldBy(line)
    }, {
      for (final line in cart.cartList)
        if (line.isChecked ?? false) line.id: _toldBy(line)
    });
  }

  static (int?, double?, double?) _toldBy(CartModel line) =>
      (line.quantity, line.price, line.discount);

  void _reckon(CartController cart, CheckoutController checkout,
      CouponController coupon) {
    _order = widget.totalOrderAmount + widget.discount;
    if (!_isTaxInside) {
      _tax = CartHelper().calculateVatTax(cart.cartList);
    }
    _couponDiscount = coupon.discount ?? 0;
    _referralDiscount = checkout.referralAmount?.amount ?? 0;
  }

  Widget _receipt() {
    String words(String key) => getTranslated(key, context)!;

    return LavkooReceipt(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      title: words('order_summary'),
      sums: [
        LavkooSum(words('sub_total'), _order,
            note: countOfPieces(context, widget.quantity)),
        LavkooSum(words('shipping_fee'), widget.shippingFee,
            // What the shop quotes for customs duty, right after the shipping it is charged beside (H1-09).
            below: const CustomsDutyAmountWidget()),
        if (widget.discount != 0)
          LavkooSum(words('discount'), widget.discount, isLess: true),
        if (_couponDiscount != 0)
          LavkooSum(words('coupon_voucher'), _couponDiscount, isLess: true),
        if (_referralDiscount > 0)
          LavkooSum(words('referral_discount'), _referralDiscount,
              isLess: true),
        if (!_isTaxInside) LavkooSum(words('tax'), _tax),
      ],
      total: LavkooSum(words('total_payable'), _payableAmount,
          note: _isTaxInside ? words('inc_vat_tax') : null,
          // The name of that tax, on an order that crosses a border; the controller holds null for every other one (H-189).
          below: const OrderTaxNoteWidget()),
    );
  }

  /// A way of paying later may stop taking the order when a coupon changes what it comes to. On one page it goes from the ways that lie open, and
  /// the customer is asked again.
  bool _hasPayment(CheckoutController checkout) =>
      (checkout.paymentMethodIndex != -1 &&
          (!_isOnOnePage ||
              WaysToPay.onlineFor(context, _payableAmount)
                  .contains(checkout.paymentMethodIndex))) ||
      checkout.isCODChecked ||
      checkout.isOfflineChecked ||
      checkout.isWalletChecked;

  Future<void> _proceed() async {
    if (_isLookingAgain || (!_isOnOnePage && !_isAddressed())) return;

    final checkout = Provider.of<CheckoutController>(context, listen: false);
    if (checkout.waysOfTheBasket?.isBeingPaid ?? false) {
      _warn('we_are_confirming_your_payment_do_not_pay_again');
      return;
    }
    if (checkout.isCheckCreateAccount &&
        !(passwordFormKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_hasPayment(checkout) &&
        !checkout.hasTheEmailFor(
            _emailAsked(checkout), checkout.chosenWay)) {
      _warn(checkout.emailFault!);
      if (_email.currentContext case final email?) {
        await Scrollable.ensureVisible(email,
            alignment: .3, duration: const Duration(milliseconds: 300));
      }
      return;
    }
    if (_hasPayment(checkout) && !await _hasItsPlan(checkout)) return;
    if (_isOnOnePage) {
      final isSettled = await _settleThePage(checkout);
      if (!isSettled || !mounted || !_isAddressed()) return;
    }

    if (_hasPayment(checkout)) {
      final cart = Provider.of<CartController>(context, listen: false);
      setState(() => _isLookingAgain = true);
      await cart.getCartData(context,
          reload: false,
          couponCode: _coupon.isApplied ? _coupon.couponCode : null);
      if (!mounted) return;
      setState(() => _isLookingAgain = false);
      if (_isAnotherBasket(cart, checkout) || !_isAddressed()) return;
      // An address that was written on this page may have brought another sum, and another sum has plans of its own.
      if (!await _hasItsPlan(checkout)) return;
    }

    _pay(checkout);
  }

  /// A company with plans to choose between is not paid with before one is chosen. The customer is brought to them.
  Future<bool> _hasItsPlan(CheckoutController checkout) async {
    if (checkout.plansOfTheWay.isAsking) {
      setState(() => _isLookingAgain = true);
    }
    final bool isSettled = await checkout.plansOfTheWay.areSettled();
    if (!mounted) return false;
    if (_isLookingAgain) setState(() => _isLookingAgain = false);
    if (isSettled) return true;

    _warn('choose_the_plan_you_pay_by');
    if (_isOnOnePage) {
      if (_waysToPay.currentContext case final ways?) {
        await Scrollable.ensureVisible(ways,
            duration: const Duration(milliseconds: 300));
      }
    } else {
      _openSheet(PaymentMethodBottomSheetWidget(
          onlyDigital: widget.onlyDigital, payableAmount: _payableAmount));
    }
    return false;
  }

  /// The one button does here what the pages of an address and of a way to pay do elsewhere. The way to pay is looked at first, so that no
  /// address is kept for an order that stops there.
  Future<bool> _settleThePage(CheckoutController checkout) async {
    if (!_hasPayment(checkout)) {
      setState(() => _hasAskedWithoutPayment = true);
      if (_waysToPay.currentContext case final ways?) {
        await Scrollable.ensureVisible(ways,
            duration: const Duration(milliseconds: 300));
      }
      return false;
    }
    checkout.onChangeCashChangesAmount(
        checkout.isCODChecked ? double.tryParse(_change.text) : null);
    setState(() => _isLookingAgain = true);
    final isSettled = await _address.currentState?.settle() ?? false;
    if (!mounted) return false;
    setState(() => _isLookingAgain = false);

    return isSettled;
  }

  /// Whether it is known where the order and its bill go. Where it is not, the customer is told what is missing and brought to it.
  bool _isAddressed() {
    final orderProvider =
        Provider.of<CheckoutController>(context, listen: false);

    if (orderProvider.deliveryAddress == null && widget.hasPhysical) {
      RouterHelper.getSavedAddressListRoute(fromGuest: _isGuest);
      _warn('select_a_shipping_address');
      return false;
    }
    if (orderProvider.deliveryAddressRefusal != null) {
      // The order is not attempted to an address this storefront cannot be sent a parcel at (J-14).
      // The server refuses it anyway; stopping it here is what tells the customer which address is the
      // problem instead of letting the refusal arrive after the payment method and the coupon.
      showCustomSnackBarWidget(
          orderProvider.deliveryAddressRefusal, Get.context!,
          snackBarType: SnackBarType.error);
      return false;
    }
    if (orderProvider.billingAddressIndex == null &&
        !widget.hasPhysical &&
        !_billingAddress) {
      _warn('you_cant_place_order_of_digital_product_without_billing_address');
      return false;
    }
    if (_billingAddress && orderProvider.billAddress == null) {
      RouterHelper.getSavedBillingAddressListRoute(fromGuest: _isGuest);
      _warn('select_a_billing_address');
      return false;
    }
    return true;
  }

  /// A guest who writes the address on this page writes an e-mail address in it, and is not asked for a second one.
  EmailAsked? _emailAsked(CheckoutController checkout) => _isOnOnePage &&
          _isGuest &&
          checkout.deliveryAddress == null &&
          checkout.billAddress == null
      ? null
      : checkout.waysOfTheBasket?.email;

  void _warn(String key) =>
      showCustomSnackBarWidget(getTranslated(key, Get.context!), Get.context!,
          snackBarType: SnackBarType.warning);

  void _pay(CheckoutController checkout) {
    final coupon = Provider.of<CouponController>(context, listen: false);
    final profile = Provider.of<ProfileController>(context, listen: false);
    final hasCoupon = coupon.discount != null && coupon.discount != 0;
    final String orderNote = checkout.orderNoteController.text.trim();
    final String couponCode = hasCoupon ? coupon.couponCode : '';
    final String couponAmount = hasCoupon ? coupon.discount.toString() : '0';
    // On one page there is one address: the order's, and the bill's alone where nothing is shipped.
    final AddressModel? goesTo =
        _isOnOnePage ? checkout.billAddress : checkout.deliveryAddress;
    final String addressId = '${goesTo?.id ?? ''}';
    final String billingAddressId =
        _billingAddress ? '${checkout.billAddress?.id ?? ''}' : '';

    checkout.keepWhatIsOrdered(_whatIsOrdered(checkout));

    if (checkout.paymentMethodIndex != -1) {
      checkout.digitalPaymentPlaceOrder(
          orderNote: orderNote,
          customerId: _isGuest
              ? Provider.of<AuthController>(context, listen: false)
                  .getGuestToken()
              : profile.userInfoModel?.id.toString(),
          addressId: addressId,
          billingAddressId: billingAddressId,
          couponCode: couponCode,
          couponDiscount: couponAmount,
          paymentMethod: checkout.selectedDigitalPaymentMethodName);
    } else if (checkout.isCODChecked && !widget.onlyDigital) {
      checkout.placeOrder(
          callback: _callback,
          addressID: addressId,
          couponCode: couponCode,
          couponAmount: couponAmount,
          billingAddressId: billingAddressId,
          orderNote: orderNote);
    } else if (checkout.isOfflineChecked) {
      RouterHelper.getOfflinePaymentScreen(
          payableAmount: _payableAmount,
          callback: _callback,
          isOnOnePage: _isOnOnePage);
    } else if (checkout.isWalletChecked) {
      _openTheWallet(
          balance: profile.balance ?? 0,
          onPay: () => checkout.placeOrder(
              callback: _callback,
              wallet: true,
              addressID: addressId,
              couponCode: couponCode,
              couponAmount: couponAmount,
              billingAddressId: billingAddressId,
              orderNote: orderNote));
    } else {
      setState(() => _hasAskedWithoutPayment = true);
      _openSheet(PaymentMethodBottomSheetWidget(
          onlyDigital: widget.onlyDigital, payableAmount: _payableAmount));
    }
  }

  void _openTheWallet({required double balance, required VoidCallback onPay}) =>
      _openSheet(WalletPaymentWidget(
          currentBalance: balance,
          orderAmount: _payableAmount,
          onTap: () {
            if (balance < _payableAmount) {
              _warn('insufficient_balance');
              return;
            }
            Navigator.pop(context);
            onPay();
          }));

  void _openSheet(Widget sheet) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet);

  /// For the page that thanks for the order: the basket is empty by then.
  PlacedOrder _whatIsOrdered(CheckoutController checkout) => PlacedOrder(
        photos: [
          for (final line in widget.cartList)
            if (line.productInfo?.thumbnailFullUrl?.path case final photo?)
              photo,
        ],
        pieces: widget.quantity,
        amount: _payableAmount,
        payment: ChoosePaymentWidget.wayOf(context, checkout),
      );

  void _callback(bool isSuccess, String message, String orderID,
      bool createAccount) async {
    if (!isSuccess) {
      showCustomSnackBarWidget(message, context,
          snackBarType: SnackBarType.error);
      return;
    }

    final checkout = Provider.of<CheckoutController>(context, listen: false);
    // ✅ Meta Tracking: Purchase event
    if (checkout.getFirstOrderId(orderID) case final String orderId?) {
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

    _isTaken = true;
    checkout.orderIsTaken(PlacedOrder.numbersIn(orderID),
        hasOpenedAccount: createAccount);
    RouterHelper.getOrderPlacedRoute();
  }
}

/// Says that the basket is another one by now, and leads to it.
class _BackToTheBasket extends StatelessWidget {
  const _BackToTheBasket();

  @override
  Widget build(BuildContext context) => LavkooActionBar(
        summary: Semantics(
          liveRegion: true,
          child: Row(children: [
            const LavkooMark(icon: Icons.shopping_bag_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(getTranslated('basket_has_changed', context)!,
                  style: textMedium.copyWith(
                      fontSize: 15,
                      height: 1.5,
                      color: LavkooLook.of(context).palette.text)),
            ),
          ]),
        ),
        child: CustomButton(
            buttonText: getTranslated('look_at_the_basket', context),
            onTap: () => RouterHelper.getCartScreenRoute(
                action: RouteAction.pushReplacement)),
      );
}
