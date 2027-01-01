import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_bones.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_delivery_row.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_free_delivery.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_pay_bar.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_shop.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_sums.dart';
import 'package:syriapharmacy/features/checkout/widgets/coupon_apply_widget.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/identities/widgets/way_back_to_the_small_shop.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/later_under_a_price.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/checkout_sale_gate.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The basket: how far it is from free delivery, what is in it shop by shop, a coupon, what it all
/// comes to, and the way on in reach of the thumb.
class CartScreen extends StatefulWidget {
  final bool fromCheckout;
  final int sellerId;
  final bool showBackButton;
  final bool fromDashboard;
  const CartScreen(
      {super.key,
      this.fromCheckout = false,
      this.sellerId = 1,
      this.showBackButton = true,
      this.fromDashboard = false});

  @override
  CartScreenState createState() => CartScreenState();
}

class CartScreenState extends State<CartScreen> {
  final Map<String?, GlobalKey> _shops = {};

  /// Where one way of sending is chosen for the whole basket.
  final GlobalKey _sending = GlobalKey();
  final TextEditingController _coupon = TextEditingController();

  /// The customer asked to go on, so what is still missing is said out loud.
  bool _hasAsked = false;

  /// The shop that keeps the order from going on is lit for a moment.
  bool _isPointing = false;

  ConfigModel get _config => context.read<SplashController>().configModel!;

  bool get _isSentByShops => _config.shippingMethod == 'sellerwise_shipping';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cart = context.read<CartController>();
    final coupon = context.read<CouponController>();
    if (!context.read<AuthController>().isLoggedIn()) {
      coupon.removePrevCouponData();
    }
    final isKnown = cart.cartList.isNotEmpty || coupon.isApplied;
    await (isKnown ? cart.readAgain() : cart.getCartData(context));
    if (mounted) setState(cart.setCartData);
  }

  /// The page stays while the customer shops on, so this is asked again for every shop that comes into the basket. Where an order is made on
  /// one page, one that goes one way takes the first there is while none was chosen, and the customer is not asked for it.
  void _askHowItIsSent(CartBill bill) {
    final shipping = context.read<ShippingController>();
    if (_isSentByShops) {
      shipping.getShippingMethod(
          context, [for (final group in bill.groups) group.lines]);
    } else {
      shipping.getAdminShippingMethodList(context,
          // Otherwise the products or their categories say what sending them costs, and there is no way to choose.
          takesTheFirst:
              _config.capabilities.has(Capabilities.orderOnOnePage) &&
                  _config.inhouseSelectedShippingType == 'order_wise');
    }
  }

  CartBill _billOf(BuildContext context, CartController cart) => CartBill(
        cart.cartList,
        sending: context.watch<ShippingController>().chosenShippingList,
        isTaxApart: _config.systemTaxIncludeStatus != 1,
        coupon: context.watch<CouponController>().discount ?? 0,
      );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    context.watch<SplashController>();
    final CheckoutSaleGate saleGate =
        Provider.of<StorefrontController>(context).saleGate;
    final bill = _billOf(context, cart);
    final isWaiting = cart.cartLoading;
    if (cart.getData && !isWaiting) _askHowItIsSent(bill);
    final isEmpty = !isWaiting && cart.cartList.isEmpty;

    return LavkooPage(
      screen: 'shop-cart',
      isEmpty: isEmpty,
      title: getTranslated('my_cart', context)!,
      subtitle: isWaiting || isEmpty
          ? null
          : countOfItems(context, cart.cartList.length),
      hasBack: widget.showBackButton,
      onRefresh: cart.readAgain,
      bottom: isWaiting || isEmpty
          ? null
          : CartPayBar(
              total: bill.total,
              count: bill.chosen.length,
              isAsking: cart.isAsking,
              isOffered: saleGate.permits(otherwiseEnabled: true),
              onTap: () async {
                if (saleGate.showsBrowseOnlyNotice) {
                  _warn(
                      getTranslated('storefront_browse_only_notice', context)!);
                  return;
                }
                await _goOn(cart, bill);
              }),
      slivers: [
        const SliverToBoxAdapter(child: WayBackToTheSmallShop()),
        if (isWaiting)
          const SliverToBoxAdapter(child: CartBones())
        else if (isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: _empty(context))
        else
          // Every shop is built, on screen or not: the one that keeps the order from going on has to be found to be scrolled to.
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _filled(context, cart, bill, saleGate),
            ),
          ),
      ],
    );
  }

  Widget _empty(BuildContext context) => NoInternetOrDataScreenWidget(
        scene: LavkooScene.bagEmpty,
        message: 'no_product_in_cart',
        note: 'empty_basket_note',
        action: LavkooButton(
          look: LavkooLook.of(context),
          label: getTranslated('start_shopping', context)!,
          onTap: () => RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil, page: 'home'),
        ),
      );

  List<Widget> _filled(BuildContext context, CartController cart, CartBill bill,
      CheckoutSaleGate saleGate) {
    final isOneShop = _config.businessMode == 'single';
    final whole = isOneShop ? bill.groups.first : null;

    return [
      if (saleGate.showsBrowseOnlyNotice)
        const StorefrontBrowseOnlyNotice(
            margin: EdgeInsets.fromLTRB(16, 0, 16, 16)),
      if (whole?.freeDelivery case final offer? when whole!.isCarried)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: CartFreeDelivery(offer: offer),
        ),
      for (final (index, group) in bill.groups.indexed) ...[
        if (index > 0) const SizedBox(height: 22),
        CartShop(
          key: _shops.putIfAbsent(group.id, GlobalKey.new),
          group: group,
          isAsked: _hasAsked,
          isPointedAt: _isPointing,
          showsFreeDelivery: !isOneShop,
        ),
      ],
      if (bill.isCarried &&
          !_isSentByShops &&
          _config.inhouseSelectedShippingType == 'order_wise')
        CartDeliveryRow(
          key: _sending,
          groupId: null,
          sellerId: 1,
          isMissing: _hasAsked &&
              context.read<ShippingController>().chosenShippingList.isEmpty,
        ),
      if (context.read<AuthController>().isLoggedIn())
        CouponApplyWidget(couponController: _coupon, orderAmount: bill.amount),
      if (bill.hasMoreThanProducts) CartSums(bill: bill),
      LaterForTheBasket(
          bill: bill,
          coupon: bill.coupon > 0
              ? context.read<CouponController>().couponCode
              : null,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20)),
    ];
  }

  void _warn(String words) => showCustomSnackBarWidget(words, Get.context!,
      snackBarType: SnackBarType.warning);

  /// Brings what keeps the order from going on into sight, and lights it for a moment.
  Future<void> _pointAt(CartGroup? group) async {
    await _bringIntoSight(_shops[group?.id]?.currentContext, at: .1);
    if (!mounted) return;
    setState(() => _hasAsked = _isPointing = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _isPointing = false);
  }

  Future<void> _bringIntoSight(BuildContext? what, {required double at}) async {
    if (what == null) return;
    await Scrollable.ensureVisible(what,
        duration: LavkooMotion.of(context).duration,
        curve: Curves.easeInOutCubic,
        alignment: at);
  }

  /// Whether nothing of the basket keeps it from being ordered. What does is said, the first of it first.
  Future<bool> _isReady(CartController cart, CartBill bill) async {
    String nameOf(CartGroup group) => group.shop.sellerIs == 'admin'
        ? _config.inHouseShop?.name ?? ''
        : group.shop.shop?.name ?? group.shop.shopInfo ?? '';

    if (cart.cartList.isEmpty) {
      _warn(getTranslated('select_at_least_one_product', context)!);
      return false;
    }
    if (bill.groups.any((group) => group.moreThanThereIsOf != null)) {
      _warn(getTranslated('stock_out_product_in_your_cart', context)!);
      return false;
    }
    if (bill.groups
        .any((group) => group.isAnyChosen && CartShop.isShut(context, group))) {
      _warn(getTranslated('unavailable_shop_product_in_your_cart', context)!);
      return false;
    }
    if (bill.groups.where((group) => group.isTooLittle).firstOrNull
        case final group?) {
      _warn('${getTranslated('minimum_order_amount', context)} '
          '${inOnePiece(PriceConverter.convertPrice(context, group.shop.minimumOrderAmountInfo))} '
          '${getTranslated('for', context)} ${nameOf(group)}');
      await _pointAt(group);
      return false;
    }
    if (bill.chosen.isEmpty) {
      _warn(getTranslated('please_select_items', context)!);
      return false;
    }
    if (bill.groups.where((group) => group.tooFewOf != null).firstOrNull
        case final group?) {
      final line = group.tooFewOf!;
      _warn('${getTranslated('to_order', context)} '
          '${line.productInfo?.name ?? line.name} '
          '${getTranslated('min_order_quantity_is', context)} '
          '${line.productInfo?.minimumOrderQty}');
      await _pointAt(group);
      return false;
    }
    return _isSent(bill, nameOf);
  }

  /// Whether it is said how everything is sent; where it is not, the customer is brought to it.
  Future<bool> _isSent(
      CartBill bill, String Function(CartGroup group) nameOf) async {
    final shipping = context.read<ShippingController>();
    final unsent = bill.groups
        .where((group) =>
            CartShop.isSentByShop(context, group) &&
            shipping.isUnsent(group.id))
        .firstOrNull;
    if (unsent != null) {
      _warn('${getTranslated('select_all_shipping_method', context)} '
          '${getTranslated('for', context)} ${nameOf(unsent)}');
      await _pointAt(unsent);
      return false;
    }
    if (!_isSentByShops &&
        shipping.chosenShippingList.isEmpty &&
        _config.inhouseSelectedShippingType == 'order_wise' &&
        bill.isCarried) {
      _warn(getTranslated('select_shipping_method', context)!);
      setState(() => _hasAsked = true);
      await _bringIntoSight(_sending.currentContext, at: .3);
      if (mounted) CartDeliveryRow.choose(context, sellerId: 1);
      return false;
    }
    return true;
  }

  Future<void> _goOn(CartController cart, CartBill bill) async {
    if (_config.guestCheckOut == 0 &&
        !context.read<AuthController>().isLoggedIn()) {
      _askToSignIn();
      return;
    }
    if (!await _isReady(cart, bill) || !mounted) return;

    MetaTrackingService().logInitiateCheckout(
      value: bill.total,
      currency: PriceConverter.analyticsCurrencyCode(context),
      numItems: bill.pieces,
    );
    final carried = bill.groups.where((group) => group.isCarried).length;
    RouterHelper.getCheckoutScreenRoute(
      action: RouteAction.push,
      cartList: bill.chosen.toList(),
      fromProductDetails: false,
      totalOrderAmount: bill.amount,
      shippingFee: bill.shipping - bill.freeDelivery,
      discount: bill.discount,
      tax: bill.tax,
      sellerId: null,
      onlyDigital:
          bill.groups.where((group) => group.isAnyChosen).length != carried,
      hasPhysical: carried > 0,
      quantity: bill.pieces,
    );
  }

  void _askToSignIn() => showModalBottomSheet(
        backgroundColor: Colors.transparent,
        context: context,
        builder: (_) => NotLoggedInBottomSheetWidget(
          fromPage: widget.fromDashboard
              ? '${RouterHelper.dashboardScreen}?page=cart'
              : RouterHelper.cartScreen,
          onLoginSuccess: () {
            RouterHelper.getDashboardRoute(
                action: RouteAction.pushReplacement, page: 'cart');
            Get.context!.read<CartController>().mergeGuestCart();
          },
        ),
      );
}
