import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_shop_panel.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/checkout_sale_gate.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';
import 'package:syriapharmacy/helper/cart_healper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/shipping/widgets/shipping_method_bottom_sheet_widget.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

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
  final List<GlobalKey> sellerKeys = [];
  bool validated = false;
  bool singleVendor = false;

  Future<void> _loadData() async {
    await Provider.of<CartController>(Get.context!, listen: false)
        .getCartData(Get.context!);
    Provider.of<CartController>(Get.context!, listen: false).setCartData();
    if (Provider.of<SplashController>(Get.context!, listen: false)
            .configModel!
            .shippingMethod !=
        'sellerwise_shipping') {
      Provider.of<ShippingController>(Get.context!, listen: false)
          .getAdminShippingMethodList(Get.context!);
    }
  }

  /// The shop that keeps the order from going on is lit for a moment.
  bool _isLit = false;

  void _light() {
    if (!mounted) return;
    setState(() {
      _isLit = true;
      validated = true;
    });
    Future.delayed(const Duration(milliseconds: 700)).then((_) {
      if (mounted) setState(() => _isLit = false);
    });
  }

  Future<void> _scrollToSeller(int? index) async {
    if (index == null) return;
    final context = sellerKeys[index].currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(context,
        duration: LavkooMotion.of(context).duration,
        curve: Curves.easeInOutCubic,
        alignment: .1);
  }

  @override
  void initState() {
    _loadData();
    singleVendor = Provider.of<SplashController>(Get.context!, listen: false)
            .configModel
            ?.businessMode ==
        "single";
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SplashController>(builder: (context, configProvider, _) {
      return Consumer<ShippingController>(
          builder: (context, shippingController, _) {
        return Consumer<CartController>(builder: (context, cart, child) {
          final CheckoutSaleGate saleGate =
              Provider.of<StorefrontController>(context).saleGate;
          double amount = 0.0;
          double shippingAmount = 0.0;
          double discount = 0.0;
          double tax = 0.0;
          int totalQuantity = 0;
          bool onlyDigital = true;
          List<CartModel> cartList = [];
          cartList.addAll(cart.cartList);
          bool isItemChecked = false;
          int totalItemCheckedCount = 0;

          for (CartModel cart in cartList) {
            if (cart.productType == "physical" && cart.isChecked!) {
              onlyDigital = false;
            }
          }

          List<String?> orderTypeShipping = [];
          List<String?> sellerList = [];
          List<List<String>> productType = [];
          List<CartModel> sellerGroupList = [];
          List<List<CartModel>> cartProductList = [];
          List<List<int>> cartProductIndexList = [];

          for (CartModel cart in cartList) {
            if (cart.isChecked! && !isItemChecked) {
              isItemChecked = true;
            }
            if (!sellerList.contains(cart.cartGroupId)) {
              sellerList.add(cart.cartGroupId);
              cart.isGroupChecked = false;
              sellerGroupList.add(cart);
            }
            if (cart.isChecked ?? false) {
              totalItemCheckedCount += 1;
            }
          }

          for (CartModel? seller in sellerGroupList) {
            List<CartModel> cartLists = [];
            List<int> indexList = [];
            List<String> productTypeList = [];
            bool isSellerChecked = true;
            for (CartModel cart in cartList) {
              if (seller?.cartGroupId == cart.cartGroupId) {
                cartLists.add(cart);
                indexList.add(cartList.indexOf(cart));
                productTypeList.add(cart.productType!);
                if (!cart.isChecked!) {
                  isSellerChecked = false;
                } else if (cart.isChecked!) {
                  seller?.isGroupItemChecked = true;
                }
              }
            }

            cartProductList.add(cartLists);
            productType.add(productTypeList);
            cartProductIndexList.add(indexList);
            if (isSellerChecked) {
              seller?.isGroupChecked = true;
            }
          }

          double freeDeliveryAmountDiscount = 0;
          for (var seller in sellerGroupList) {
            if (seller.freeDeliveryOrderAmount?.status == 1 &&
                seller.isGroupItemChecked!) {
              freeDeliveryAmountDiscount +=
                  seller.freeDeliveryOrderAmount!.shippingCostSaved!;
            }
            if (seller.shippingType == 'order_wise') {
              orderTypeShipping.add(seller.shippingType);
            }
          }

          if (cart.getData &&
              configProvider.configModel!.shippingMethod ==
                  'sellerwise_shipping') {
            shippingController.getShippingMethod(context, cartProductList);
          }

          for (int i = 0; i < cart.cartList.length; i++) {
            if (cart.cartList[i].isChecked!) {
              totalQuantity += cart.cartList[i].quantity!;
              amount += (cart.cartList[i].price! - cart.cartList[i].discount!) *
                  cart.cartList[i].quantity!;
              discount +=
                  cart.cartList[i].discount! * cart.cartList[i].quantity!;
              if (Provider.of<SplashController>(Get.context!, listen: false)
                      .configModel
                      ?.systemTaxIncludeStatus !=
                  1) {
                tax = CartHelper().calculateVatTax(cartList);
              }
            }
          }
          for (int i = 0;
              i < shippingController.chosenShippingList.length;
              i++) {
            if (shippingController.chosenShippingList[i].isCheckItemExist ==
                    1 &&
                !onlyDigital) {
              shippingAmount +=
                  shippingController.chosenShippingList[i].shippingCost!;
            }
          }

          for (int j = 0; j < cartList.length; j++) {
            if (cartList[j].isChecked!) {
              shippingAmount += cart.cartList[j].shippingCost ?? 0;
            }
          }

          while (sellerKeys.length < sellerList.length) {
            sellerKeys.add(GlobalKey());
          }

          final requiredMinOrderQtyCart = _getRequiredMinOrderQtyCartModel(
              sellerGroupList, cartProductList);
          final requiredShippingCartModel =
              _getRequiredShippingCartModel(sellerGroupList, cartProductList);
          final requiredMinOrderAmountCart =
              _getRequiredMinOrderAmountCartModel(
                  sellerGroupList, cartProductList);

          final int totalPhysical = cartProductList
              .where((group) => group.any(
                  (one) => one.productType == 'physical' && one.isChecked!))
              .length;
          final double total =
              amount + tax + shippingAmount - freeDeliveryAmountDiscount;

          final palette = LavkooLook.of(context).palette;
          final hasItems = !cart.cartLoading && cartList.isNotEmpty;

          return LavkooPage(
            screen: 'shop-cart',
            isEmpty: !cart.cartLoading && cartList.isEmpty,
            title: getTranslated('my_cart', context)!,
            subtitle: hasItems ? countOfItems(context, cartList.length) : null,
            hasBack: widget.showBackButton,
            onRefresh: () => cart.getCartData(context),
            bottom: !hasItems
                ? null
                : LavkooActionBar(
                    summary: Row(children: [
                      Expanded(
                        child: Text.rich(TextSpan(
                            text: getTranslated('total_price', context),
                            style: textBold.copyWith(
                                fontSize: 15, color: palette.text),
                            children: [
                              if (configProvider
                                      .configModel?.systemTaxIncludeStatus ==
                                  1)
                                TextSpan(
                                    text:
                                        ' ${getTranslated('inc_vat_tax', context)}',
                                    style: textRegular.copyWith(
                                        fontSize: 12.5,
                                        color: palette.mutedText)),
                            ])),
                      ),
                      const SizedBox(width: 12),
                      Text(PriceConverter.convertPrice(context, total),
                          style: tajawalBlack.copyWith(
                              fontSize: 21, color: palette.primary)),
                    ]),
                    child: _CheckoutButton(
                        isOffered: saleGate.permits(otherwiseEnabled: true),
                        count: totalItemCheckedCount,
                        onTap: () async {
                                          if (saleGate.showsBrowseOnlyNotice) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'storefront_browse_only_notice',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                            return;
                                          }

                                          bool hasNull = false;
                                          bool minimum = false;
                                          bool stockOutProduct = false;
                                          bool closeShop = false;
                                          double total = 0;

                                          if (configProvider.configModel!
                                                  .shippingMethod ==
                                              'sellerwise_shipping') {
                                            for (int index = 0;
                                                index < sellerGroupList.length;
                                                index++) {
                                              bool hasPhysical = false;
                                              for (CartModel cart
                                                  in cartProductList[index]) {
                                                if (cart.productType ==
                                                    'physical') {
                                                  hasPhysical = true;
                                                  break;
                                                }
                                              }

                                              if (hasPhysical &&
                                                  sellerGroupList[index]
                                                      .isGroupItemChecked! &&
                                                  sellerGroupList[index]
                                                          .shippingType ==
                                                      'order_wise' &&
                                                  Provider.of<ShippingController>(
                                                              context,
                                                              listen: false)
                                                          .shippingList![index]
                                                          .shippingIndex ==
                                                      -1 &&
                                                  sellerGroupList[index]
                                                      .isGroupItemChecked!) {
                                                hasNull = true;
                                                break;
                                              }
                                            }
                                          }

                                          for (int index = 0;
                                              index < sellerGroupList.length;
                                              index++) {
                                            total = 0;
                                            for (CartModel cart
                                                in cartProductList[index]) {
                                              if (cart.isChecked ?? false) {
                                                total += (cart.price! -
                                                        cart.discount!) *
                                                    cart.quantity!;
                                              }
                                            }
                                            log("===Here===>$total======${sellerGroupList[index].minimumOrderAmountInfo!}>");
                                            if (total <
                                                sellerGroupList[index]
                                                    .minimumOrderAmountInfo!) {
                                              minimum = true;
                                            }
                                          }

                                          for (int index = 0;
                                              index < sellerGroupList.length;
                                              index++) {
                                            for (CartModel cart
                                                in cartProductList[index]) {
                                              if (cart.isChecked == true &&
                                                  cart.quantity! >
                                                      cart.productInfo!
                                                          .totalCurrentStock! &&
                                                  cart.productType ==
                                                      "physical") {
                                                stockOutProduct = true;
                                                break;
                                              }
                                            }
                                          }

                                          for (int index = 0;
                                              index < sellerGroupList.length;
                                              index++) {
                                            if (sellerGroupList[index]
                                                    .shop
                                                    ?.vacationEndDate !=
                                                null) {
                                              bool vacationIsOn =
                                                  ShopHelper.isVacationActive(
                                                context,
                                                startDate:
                                                    sellerGroupList[index]
                                                        .shop
                                                        ?.vacationStartDate,
                                                endDate: sellerGroupList[index]
                                                    .shop
                                                    ?.vacationEndDate,
                                                vacationDurationType:
                                                    sellerGroupList[index]
                                                        .shop
                                                        ?.vacationDurationType,
                                                vacationStatus:
                                                    sellerGroupList[index]
                                                        .shop
                                                        ?.vacationStatus,
                                                isInHouseSeller:
                                                    sellerGroupList[index]
                                                            .shop
                                                            ?.id ==
                                                        0,
                                              );

                                              if ((vacationIsOn ||
                                                      (sellerGroupList[index]
                                                              .shop
                                                              ?.temporaryClose ??
                                                          false)) &&
                                                  (sellerGroupList[index]
                                                          .isGroupItemChecked ??
                                                      false)) {
                                                closeShop = true;
                                                break;
                                              }
                                            }
                                          }

                                          if (configProvider
                                                      .configModel?.guestCheckOut ==
                                                  0 &&
                                              !Provider.of<AuthController>(
                                                      context,
                                                      listen: false)
                                                  .isLoggedIn()) {
                                            showModalBottomSheet(
                                                backgroundColor:
                                                    Colors.transparent,
                                                context: context,
                                                builder: (_) =>
                                                    NotLoggedInBottomSheetWidget(
                                                        fromPage: widget
                                                                .fromDashboard
                                                            ? '${RouterHelper.dashboardScreen}?page=cart'
                                                            : RouterHelper
                                                                .cartScreen,
                                                        onLoginSuccess: () {
                                                          RouterHelper.getDashboardRoute(
                                                              action: RouteAction
                                                                  .pushReplacement,
                                                              page: 'cart');
                                                          Provider.of<CartController>(
                                                                  context,
                                                                  listen: false)
                                                              .mergeGuestCart();
                                                        }));
                                          } else if (cart.cartList.isEmpty) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'select_at_least_one_product',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                          } else if (stockOutProduct) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'stock_out_product_in_your_cart',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                          } else if (closeShop) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'unavailable_shop_product_in_your_cart',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                          } else if (minimum) {
                                            showCustomSnackBarWidget(
                                                '${getTranslated('minimum_order_amount', Get.context!)} ${PriceConverter.convertPrice(Get.context!, requiredMinOrderAmountCart?.sellerCart.minimumOrderAmountInfo)} ${getTranslated('for', Get.context!)}  ${requiredMinOrderAmountCart?.sellerCart.sellerIs == 'admin' ? Provider.of<SplashController>(context, listen: false).configModel?.inHouseShop?.name : requiredShippingCartModel?.sellerCart.shop?.name}',
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                            await _scrollToSeller(requiredMinOrderAmountCart
                                                    ?.sellerIndex);
                                            _light();
                                          } else if (!isItemChecked) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'please_select_items',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                          } else if (requiredMinOrderQtyCart !=
                                              null) {
                                            showCustomSnackBarWidget(
                                                '${getTranslated('to_order', Get.context!)} ${requiredMinOrderQtyCart.productCart.name} ${getTranslated('min_order_quantity_is', Get.context!)} ${requiredMinOrderQtyCart.productCart.productInfo?.minimumOrderQty}',
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                            await _scrollToSeller(requiredMinOrderQtyCart
                                                    .sellerIndex);
                                            _light();
                                          } else if (hasNull &&
                                              configProvider.configModel!
                                                      .shippingMethod ==
                                                  'sellerwise_shipping' &&
                                              !onlyDigital) {
                                            showCustomSnackBarWidget(
                                                '${getTranslated('select_all_shipping_method', context)} ${getTranslated('for', Get.context!)} ${requiredShippingCartModel?.sellerCart.sellerIs == 'admin' ? Provider.of<SplashController>(context, listen: false).configModel?.inHouseShop?.name : requiredShippingCartModel?.sellerCart.shop?.name}',
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);

                                            await _scrollToSeller(requiredShippingCartModel
                                                    ?.sellerIndex);
                                            _light();
                                          } else if (shippingController
                                                  .chosenShippingList.isEmpty &&
                                              configProvider.configModel!
                                                      .shippingMethod !=
                                                  'sellerwise_shipping' &&
                                              configProvider.configModel!
                                                      .inhouseSelectedShippingType ==
                                                  'order_wise' &&
                                              !onlyDigital) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'select_shipping_method',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);

                                            showModalBottomSheet(
                                                context: context,
                                                isScrollControlled: true,
                                                backgroundColor:
                                                    Colors.transparent,
                                                builder: (context) =>
                                                    const ShippingMethodBottomSheetWidget(
                                                        groupId:
                                                            'all_cart_group',
                                                        sellerIndex: 0,
                                                        sellerId: 1));
                                          } else {
                                            // ✅ Meta Tracking: Initiate Checkout
                                            MetaTrackingService().logInitiateCheckout(
                                              value: amount + tax + shippingAmount - freeDeliveryAmountDiscount,
                                              currency: PriceConverter.analyticsCurrencyCode(context),
                                              numItems: totalQuantity,
                                            );
                                            int sellerGroupLenght = 0;

                                            for (CartModel seller
                                                in sellerGroupList) {
                                              if (seller.isGroupItemChecked!) {
                                                sellerGroupLenght += 1;
                                              }
                                            }
                                            RouterHelper.getCheckoutScreenRoute(
                                              action: RouteAction.push,
                                              cartList: cartList,
                                              fromProductDetails: false,
                                              totalOrderAmount: amount,
                                              shippingFee: shippingAmount -
                                                  freeDeliveryAmountDiscount,
                                              discount: discount,
                                              tax: tax,
                                              sellerId: null,
                                              onlyDigital: sellerGroupLenght !=
                                                  totalPhysical,
                                              hasPhysical: totalPhysical > 0,
                                              quantity: totalQuantity,
                                            );
                                          }
                                        }),
                  ),
            slivers: [
              if (cart.cartLoading)
                const SliverToBoxAdapter(
                    child: LavkooSkeleton(count: 4, height: 128))
              else if (cartList.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: NoInternetOrDataScreenWidget(
                      icon: Images.emptyCart,
                      icCart: true,
                      isNoInternet: false,
                      message: 'no_product_in_cart'),
                )
              else ...[
                if (singleVendor &&
                    sellerGroupList.first.freeDeliveryOrderAmount?.status ==
                        1 &&
                    CartHelper().hasPhysical(cartProductList) &&
                    sellerGroupList.first.isGroupItemChecked!)
                  SliverToBoxAdapter(
                    child: LavkooPanel(
                      child: CartFreeDelivery(
                          offer:
                              sellerGroupList.first.freeDeliveryOrderAmount!),
                    ),
                  ),
                // Every shop is built, on screen or not: the one that keeps the order from going on has to be found to be scrolled to.
                SliverToBoxAdapter(
                  child: Column(children: [
                    if (saleGate.showsBrowseOnlyNotice)
                      const StorefrontBrowseOnlyNotice(
                          margin: EdgeInsets.fromLTRB(16, 4, 16, 14)),
                    for (final (index, seller) in sellerGroupList.indexed)
                      CartShopPanel(
                        key: sellerKeys[index],
                        seller: seller,
                        items: cartProductList[index],
                        indexes: cartProductIndexList[index],
                        sellerIndex: index,
                        isValidated: validated,
                        isLit: _isLit,
                        showsFreeDelivery: !singleVendor,
                        fromCheckout: widget.fromCheckout,
                        onOpenShop: () => _storeScreenRouteCall(seller),
                      ),
                  ]),
                ),
                if (!onlyDigital &&
                    configProvider.configModel!.shippingMethod !=
                        'sellerwise_shipping' &&
                    configProvider.configModel!.inhouseSelectedShippingType ==
                        'order_wise')
                  SliverToBoxAdapter(
                    child: LavkooPanel(
                      padding: EdgeInsets.zero,
                      child: CartShippingRow(
                          groupId: 'all_cart_group',
                          sellerIndex: 0,
                          sellerId: 1),
                    ),
                  ),
                // What the total is made of, when there is more to it than the products.
                if (discount > 0 ||
                    tax > 0 ||
                    shippingAmount > 0 ||
                    freeDeliveryAmountDiscount > 0)
                  SliverToBoxAdapter(
                    child: LavkooPanel(
                      title: getTranslated('order_summary', context),
                      child: Column(children: [
                        for (final (label, value, isLess) in [
                          ('sub_total', amount + discount, false),
                          if (discount > 0) ('discount', discount, true),
                          if (shippingAmount > 0)
                            ('shipping_cost', shippingAmount, false),
                          if (freeDeliveryAmountDiscount > 0)
                            (
                              'free_delivery',
                              freeDeliveryAmountDiscount,
                              true
                            ),
                          if (tax > 0) ('tax', tax, false),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(children: [
                              Expanded(
                                child: Text(getTranslated(label, context)!,
                                    style: textRegular.copyWith(
                                        fontSize: 14,
                                        color: palette.mutedText)),
                              ),
                              Text(
                                  '${isLess ? '− ' : ''}${PriceConverter.convertPrice(context, value)}',
                                  textDirection: TextDirection.ltr,
                                  style: textBold.copyWith(
                                      fontSize: 14,
                                      color: isLess
                                          ? palette.success
                                          : palette.text)),
                            ]),
                          ),
                      ]),
                    ),
                  ),
              ],
            ],
          );
        });
      });
    });
  }

  ({CartModel sellerCart, int? sellerIndex})? _getRequiredShippingCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    bool hasNull;
    if (configModel!.shippingMethod == 'sellerwise_shipping') {
      for (int index = 0; index < sellerGroupList.length; index++) {
        bool hasPhysical = false;
        for (CartModel cart in cartProductList[index]) {
          if (cart.productType == 'physical') {
            hasPhysical = true;
            break;
          }
        }

        if (hasPhysical &&
            sellerGroupList[index].isGroupItemChecked! &&
            sellerGroupList[index].shippingType == 'order_wise' &&
            Provider.of<ShippingController>(context, listen: false)
                    .shippingList !=
                null &&
            Provider.of<ShippingController>(context, listen: false)
                .shippingList!
                .isNotEmpty &&
            Provider.of<ShippingController>(context, listen: false)
                    .shippingList![index]
                    .shippingIndex ==
                -1 &&
            sellerGroupList[index].isGroupItemChecked!) {
          // it breaks here ovider.of<ShippingController>(context, listen: false).shippingList![index].

          hasNull = true;
          return (sellerCart: sellerGroupList[index], sellerIndex: index);
        }
      }
    }
    return null;
  }

  ({CartModel productCart, CartModel sellerCart, int? sellerIndex})?
      _getRequiredMinOrderQtyCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    for (int index = 0; index < sellerGroupList.length; index++) {
      for (CartModel cart in cartProductList[index]) {
        if (cart.isChecked == true &&
            cart.quantity! < (cart.productInfo?.minimumOrderQty ?? 1)) {
          return (
            productCart: cart,
            sellerCart: sellerGroupList[index],
            sellerIndex: index
          );
        }
      }
    }
    return null;
  }

  ({CartModel productCart, CartModel sellerCart, int sellerIndex})?
      _getRequiredMinOrderAmountCartModel(
    List<CartModel> sellerGroupList,
    List<List<CartModel>> cartProductList,
  ) {
    double total;
    bool minimum = false;
    for (int index = 0; index < sellerGroupList.length; index++) {
      total = 0;
      for (CartModel cart in cartProductList[index]) {
        if (cart.isChecked ?? false) {
          total += (cart.price! - cart.discount!) * cart.quantity!;
        }
      }
      log("===Here===>$total======${sellerGroupList[index].minimumOrderAmountInfo!}>");
      if (total < sellerGroupList[index].minimumOrderAmountInfo!) {
        minimum = true;
        return (
          productCart: cartProductList[0][0],
          sellerCart: sellerGroupList[index],
          sellerIndex: index
        );
      }
    }
    return null;
  }

  void _storeScreenRouteCall(CartModel sellerList) {
    if (sellerList.sellerIs == 'admin') {
      RouterHelper.getTopSellerRoute(
          action: RouteAction.push,
          sellerId: 0,
          slug: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inHouseShop
              ?.slug,
          fromMore: false,
          temporaryClose: Provider.of<SplashController>(context, listen: false)
                  .configModel
                  ?.inhouseTemporaryClose
                  ?.status ??
              false,
          vacationStatus: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inhouseVacationAdd
              ?.status,
          vacationEndDate: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inhouseVacationAdd
              ?.vacationEndDate,
          vacationStartDate:
              Provider.of<SplashController>(context, listen: false)
                  .configModel
                  ?.inhouseVacationAdd
                  ?.vacationStartDate,
          vacationDurationType:
              Provider.of<SplashController>(context, listen: false)
                  .configModel
                  ?.inhouseVacationAdd
                  ?.vacationDurationType,
          name: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inHouseShop
              ?.name,
          banner: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inHouseShop
              ?.bannerFullUrl
              ?.path,
          image: Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.inHouseShop
              ?.imageFullUrl
              ?.path);
    } else {
      RouterHelper.getTopSellerRoute(
          action: RouteAction.push,
          slug: sellerList.shop?.slug,
          sellerId: sellerList.shop?.sellerId,
          temporaryClose: sellerList.shop?.temporaryClose,
          vacationStatus: sellerList.shop?.vacationStatus,
          vacationEndDate: sellerList.shop?.vacationEndDate,
          vacationStartDate: sellerList.shop?.vacationStartDate,
          vacationDurationType: sellerList.shop?.vacationDurationType,
          name: sellerList.shop?.name,
          banner: sellerList.shop?.bannerFullUrl?.path,
          image: sellerList.shop?.imageFullUrl?.path);
    }
  }
}

/// Goes on to the order, with how many products go with it.
class _CheckoutButton extends StatelessWidget {
  const _CheckoutButton(
      {required this.isOffered, required this.count, required this.onTap});

  final bool isOffered;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners = BorderRadius.circular(look.shape.radiusButton);

    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: corners,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
              color: isOffered
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).disabledColor,
              borderRadius: corners),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(
              child: Text(getTranslated('checkout', context)!,
                  style: textBold.copyWith(
                      fontSize: 16, color: palette.onPrimary)),
            ),
            if (count > 0) ...[
              const SizedBox(width: 10),
              Text('($count)',
                  style: textBold.copyWith(
                      fontSize: 14,
                      color: palette.onPrimary.withValues(alpha: .8))),
            ],
          ]),
        ),
      ),
    );
  }
}
