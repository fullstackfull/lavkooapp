import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_price.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/color_selection_widget.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/min_order_quanty_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/shipping_method_dialog.dart';
import 'package:syriapharmacy/features/product_details/widgets/what_a_choice_costs.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class CartBottomSheetWidget extends StatefulWidget {
  final ProductDetailsModel? product;
  final Function? callback;

  /// The code of the colour it opens with, where one was picked before.
  final String? color;
  const CartBottomSheetWidget(
      {super.key, required this.product, this.callback, this.color});

  @override
  CartBottomSheetWidgetState createState() => CartBottomSheetWidgetState();
}

class CartBottomSheetWidgetState extends State<CartBottomSheetWidget> {
  final TextEditingController productQuantityController =
  TextEditingController();

  bool isFirstTime = true;
  int? quantity;

  /// نحفظ مرجع الكنترولر مرة واحدة: استخدام context داخل dispose أو بعد إغلاق النافذة
  /// كان يسبب الخطأ "Looking up a deactivated widget's ancestor is unsafe"،
  /// ويمنع إزالة المستمع فيبقى يُستدعى بعد إغلاق النافذة.
  late final ProductDetailsController _detailsController;

  @override
  void initState() {
    super.initState();
    _detailsController = Provider.of<ProductDetailsController>(context, listen: false);
    _detailsController.initData(widget.product!, widget.product?.minimumOrderQty ?? 1, context, color: widget.color);
    _detailsController.initDigitalVariationIndex();
    productQuantityController.text = (widget.product?.minimumOrderQty ?? 1).toString();
    _detailsController.addListener(_syncQuantity);
  }

  void _syncQuantity() {
    if (!mounted) return;
    final qty = _detailsController.quantity.toString();
    if (productQuantityController.text != qty) {
      productQuantityController.text = qty;
      productQuantityController.selection = TextSelection.fromPosition(
        TextPosition(offset: qty.length),
      );
    }
  }

  @override
  void dispose() {
    _detailsController.removeListener(_syncQuantity);
    productQuantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Consumer<ProductDetailsController>(
        builder: (ctx, productDetailsController, child) {
List<String> variationFileType = [];
                List<List<String>> extensions = [];
                String? variantKey;
                double? digitalVariantPrice;
                String? colorWiseSelectedImage = '';
                bool variationRestockRequested = false;

                if (widget.product != null &&
                    widget.product!.colorImagesFullUrl != null &&
                    widget.product!.colorImagesFullUrl!.isNotEmpty) {
                  for (int i = 0;
                  i < widget.product!.colorImagesFullUrl!.length;
                  i++) {
                    if (widget.product!.colorImagesFullUrl![i].color ==
                        '${widget.product!.colors?[productDetailsController.variantIndex ?? 0].code?.substring(1, 7)}') {
                      colorWiseSelectedImage = widget
                          .product!.colorImagesFullUrl![i].imageName?.path;
                    }
                  }
                }

                Variation? variation;
                String? variantName = (widget.product!.colors != null &&
                    widget.product!.colors!.isNotEmpty)
                    ? widget.product!
                    .colors![productDetailsController.variantIndex!].name
                    : null;
                List<String> variationList = [];
                for (int index = 0;
                index < widget.product!.choiceOptions!.length;
                index++) {
                  variationList.add(widget.product!.choiceOptions![index]
                      .options![productDetailsController.variationIndex![index]]
                      .trim());
                }

                String variationType = '';
                if (variantName != null) {
                  variationType = variantName;
                  for (var variation in variationList) {
                    variationType = '$variationType-$variation';
                  }
                } else {
                  bool isFirst = true;
                  for (var variation in variationList) {
                    if (isFirst) {
                      variationType = '$variationType$variation';
                      isFirst = false;
                    } else {
                      variationType = '$variationType-$variation';
                    }
                  }
                }

                if (widget.product?.digitalProductExtensions != null) {
                  widget.product?.digitalProductExtensions?.keys.forEach((key) {
                    variationFileType.add(key);
                    extensions
                        .add(widget.product?.digitalProductExtensions?[key]);
                  });
                }

                double? price = widget.product!.unitPrice;
                int? stock = widget.product!.currentStock;
                variationType = variationType.replaceAll(' ', '');
                for (Variation variation in widget.product!.variation!) {
                  if (variation.type == variationType) {
                    price = variation.price;
                    variation = variation;
                    stock = variation.qty;
                    break;
                  }
                }

                if (variationFileType.isNotEmpty && extensions.isNotEmpty) {
                  variantKey =
                  '${variationFileType[productDetailsController.digitalVariationIndex!]}-${extensions[productDetailsController.digitalVariationIndex!][productDetailsController.digitalVariationSubindex!]}';
                  for (int i = 0;
                  i < widget.product!.digitalVariation!.length;
                  i++) {
                    if (widget.product!.digitalVariation?[i].variantKey ==
                        variantKey) {
                      price = double.tryParse(widget
                          .product!.digitalVariation![i].price
                          .toString());
                    }
                  }
                }
                digitalVariantPrice = variantKey != null ? price : null;

                double priceWithDiscount = PriceConverter.convertWithDiscount(
                    context,
                    price,
                    (widget.product?.clearanceSale?.discountAmount ?? 0) > 0
                        ? widget.product?.clearanceSale?.discountAmount
                        : widget.product!.discount,
                    (widget.product?.clearanceSale?.discountAmount ?? 0) > 0
                        ? widget.product?.clearanceSale?.discountType
                        : widget.product!.discountType)!;

                double priceWithQuantity =
                    priceWithDiscount * productDetailsController.quantity!;

                double total = 0, avg = 0;
                for (var review in widget.product!.reviews!) {
                  total += review.rating!;
                }
                avg = total / widget.product!.reviews!.length;
                String ratting = widget.product!.reviews != null &&
                    widget.product!.reviews!.isNotEmpty
                    ? avg.toString()
                    : "0";

                CartModelBody cart = CartModelBody(
                    productId: widget.product!.id,
                    variant: (widget.product!.colors != null &&
                        widget.product!.colors!.isNotEmpty)
                        ? widget
                        .product!
                        .colors![productDetailsController.variantIndex!]
                        .name
                        : '',
                    color: (widget.product!.colors != null &&
                        widget.product!.colors!.isNotEmpty)
                        ? widget
                        .product!
                        .colors![productDetailsController.variantIndex!]
                        .code
                        : '',
                    variation: variation,
                    quantity: productDetailsController.quantity,
                    variantKey: variantKey,
                    digitalVariantPrice: digitalVariantPrice);

                if (widget.product?.productType == 'physical' &&
                    widget.product?.variation != null &&
                    widget.product!.variation!.isNotEmpty &&
                    widget.product?.isRestockRequested == 1) {
                  variationRestockRequested = widget
                      .product!.restockRequestedList!
                      .contains(variationType);
                } else {
                  variationRestockRequested = false;
                }

                final product = widget.product!;
                final cartController = context.read<CartController>();

                final matchedItem = cartController.cartList
                    .where((cartItem) => cartItem.productId == product.id)
                    .firstOrNull;

                bool isExistInCart = false;

                if ((product.choiceOptions?.isNotEmpty ?? false) ||
                    (product.digitalProductFileTypes?.isNotEmpty ?? false)) {
                  for (var cartItem in cartController.cartList) {
                    if (cartItem.productId == product.id &&
                        (cartItem.variant == variationType ||
                            cartItem.variant == variantKey)) {
                      isExistInCart = true;
                      break;
                    }
                  }
                } else {
                  isExistInCart = cartController.cartList.any((cartItem) {
                    return cartItem.productId == product.id;
                  });
                }

                int cartQuantity = matchedItem?.quantity ?? 0;

                if (isExistInCart && isFirstTime) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    Provider.of<ProductDetailsController>(context,
                        listen: false)
                        .setQuantity(cartQuantity);
                  });
                  isFirstTime = false;
                }

                // Each answers whether the server put it in the cart, or null when it was not asked.
                Future<bool?> buyNow() async {
                  final bool isLoggedIn = Provider.of<AuthController>(
                    context,
                    listen: false,
                  ).isLoggedIn();

                  if (Provider.of<SplashController>(
                            context,
                            listen: false,
                          ).configModel?.guestCheckOut ==
                          0 &&
                      !isLoggedIn) {
                    showModalBottomSheet(
                      backgroundColor: Colors.transparent,
                      context: context,
                      builder: (_) => const NotLoggedInBottomSheetWidget(
                        fromPage: RouterHelper.productDetailsScreen,
                      ),
                    );
                  } else if (stock! < widget.product!.minimumOrderQty! &&
                      widget.product!.productType == "physical") {
                    showCustomSnackBarWidget(
                      getTranslated('out_of_stock', context),
                      context,
                      snackBarType: SnackBarType.warning,
                    );
                  } else if (stock >= widget.product!.minimumOrderQty! ||
                      widget.product!.productType == "digital") {
                    final ApiResponseModel apiResponse =
                        await Provider.of<CartController>(
                          context,
                          listen: false,
                        ).addToCartAPI(
                          cart,
                          context,
                          widget.product!.choiceOptions!,
                          productDetailsController.variationIndex,
                          buyNow: 1,
                        );

                    final bool isAdded =
                        apiResponse.response?.statusCode == 200;
                    if (isAdded) {
                      _onTapBuyNow(
                        cart,
                        Get.context!,
                        widget.product!.choiceOptions!,
                        productDetailsController.variationIndex,
                        apiResponse.response,
                      );
                    }
                    return isAdded;
                  }
                  return null;
                }

                Future<bool?> addToCart() async {
                  if ((productDetailsController.quantity ?? 0) <
                      (widget.product?.minimumOrderQty ?? 1)) {
                    showCustomSnackBarWidget(
                      getTranslated(
                        'to_order_this_item_minimum_order_quantity_is',
                        context,
                      ),
                      context,
                      snackBarType: SnackBarType.warning,
                    );
                    return null;
                  }

                  if (stock! < widget.product!.minimumOrderQty! &&
                      widget.product!.productType == "physical") {
                    showCustomSnackBarWidget(
                      getTranslated('out_of_stock', context),
                      context,
                      snackBarType: SnackBarType.warning,
                    );
                  } else if (stock >= widget.product!.minimumOrderQty! ||
                      widget.product!.productType == "digital") {
                    final apiResponse =
                        await Provider.of<CartController>(
                          context,
                          listen: false,
                        ).addToCartAPI(
                          cart,
                          context,
                          widget.product!.choiceOptions!,
                          productDetailsController.variationIndex,
                        );
                    final bool isAdded =
                        apiResponse.response?.statusCode == 200;
                    if (isAdded) widget.callback?.call();
                    return isAdded;
                  }
                  return null;
                }

                
      final hasColors = widget.product!.colors?.isNotEmpty ?? false;
      final rated = double.parse(ratting) > 0;
      final isDigital = widget.product!.productType == "digital";
      final isGone = stock! <= 0 && widget.product!.productType == "physical";
      final isWaitedFor = (widget.product!.choiceOptions!.isEmpty &&
              widget.product!.colors!.isEmpty)
          ? widget.product!.isRestockRequested == 1
          : variationRestockRequested;

      return LavkooSheet(
        action: isGone
            ? _restock(cart, variationType, isWaitedFor,
                productDetailsController.variationIndex)
            : _OrderButtons(
                look: look,
                isInCart: isExistInCart,
                onBuyNow: buyNow,
                onAddToCart: addToCart),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedSwitcher(
                duration: LavkooMotion.of(context).duration,
                child: ClipRRect(
                  key: ValueKey(colorWiseSelectedImage),
                  borderRadius: look.innerCorners,
                  child: ColoredBox(
                    color: palette.surfaceAlt,
                    child: CustomImageWidget(
                        width: 104,
                        height: 104,
                        fit: BoxFit.contain,
                        image: hasColors &&
                                (widget.product!.imagesFullUrl?.isNotEmpty ??
                                    false) &&
                                colorWiseSelectedImage!.isNotEmpty
                            ? colorWiseSelectedImage
                            : '${widget.product!.thumbnailFullUrl?.path}'),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.product!.name ?? '',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 15.5,
                              height: 1.45,
                              color: palette.text)),
                      if (rated)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(children: [
                            const Icon(Icons.star_rounded,
                                size: 17, color: BrandColors.star),
                            const SizedBox(width: 3),
                            Text(
                                '${double.parse(ratting).toStringAsFixed(1)} (${widget.product?.reviewsCount ?? '0'})',
                                style: textMedium.copyWith(
                                    fontSize: 13, color: palette.mutedText)),
                          ]),
                        ),
                      const SizedBox(height: 8),
                      ProductPrice(product: widget.product!, size: 19),
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          if (hasColors)
            ColorSelectionWidget(
                product: widget.product!,
                detailsController: productDetailsController),
          for (final (index, choice) in widget.product!.choiceOptions!.indexed)
            _Kind(name: (choice.title ?? '').toCapitalized(), children: [
              for (final (i, option) in choice.options!.indexed)
                LavkooChip(option.trim(),
                    note: _costOf(option: i, of: index),
                    isOn: productDetailsController.variationIndex![index] == i,
                    onTap: () {
                  productDetailsController.setCartVariationIndex(
                      1, index, i, context);
                  isFirstTime = true;
                }),
            ]),
          for (final (index, type) in variationFileType.indexed)
            _Kind(name: type.toCapitalized(), children: [
              for (final (i, extension) in extensions[index].indexed)
                LavkooChip(extension.trim(),
                    isOn: productDetailsController.digitalVariationIndex ==
                            index &&
                        productDetailsController.digitalVariationSubindex == i,
                    onTap: () {
                  productDetailsController.setDigitalVariationIndex(
                      widget.product!.minimumOrderQty, index, i, context);
                  isFirstTime = true;
                }),
            ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                child: Text(getTranslated('quantity', context)!,
                    style: textBold.copyWith(
                        fontSize: 15, color: palette.text)),
              ),
              QuantityButton(
                  isIncrement: false,
                  quantity: productDetailsController.quantity,
                  stock: stock,
                  minimumOrderQuantity: widget.product!.minimumOrderQty,
                  digitalProduct: isDigital),
              _quantityField(productDetailsController, stock),
              QuantityButton(
                  isIncrement: true,
                  quantity: productDetailsController.quantity,
                  stock: stock,
                  minimumOrderQuantity: widget.product!.minimumOrderQty,
                  digitalProduct: isDigital),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MinOrderQuantityWidget(
                minOrderQty: widget.product?.minimumOrderQty),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(children: [
              Expanded(
                child: Text(getTranslated('total_price', context)!,
                    style: textBold.copyWith(
                        fontSize: 15, color: palette.text)),
              ),
              const SizedBox(width: 10),
              CustomDirectionalityWidget(
                child: Text(
                    PriceConverter.convertPrice(context, priceWithQuantity),
                    style: robotoBold.copyWith(
                        fontSize: 21, color: palette.primary)),
              ),
            ]),
          ),
        ]),
      );
    });
  }

  /// What the kind costs with this option in place of the one that is chosen, where the look asks for it.
  Widget? _costOf({required int option, required int of}) {
    if (!LavkooLook.of(context).components.pricesOptions ||
        (widget.product!.variation?.isEmpty ?? true)) {
      return null;
    }
    final cost = ChoiceCost.of(context, widget.product!,
        shade: _detailsController.variantIndex ?? 0,
        options: [..._detailsController.variationIndex!]..[of] = option);

    return cost == null
        ? null
        : CustomDirectionalityWidget(
            child: cost.isThere
                ? Text(cost.price)
                : CrossedOutText(cost.price));
  }

  Widget _quantityField(ProductDetailsController details, int stock) {
    final look = LavkooLook.of(context);

    return Container(
      width: 60,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
          controller: productQuantityController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: tajawalHeavy.copyWith(fontSize: 17, color: look.palette.text),
          decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: look.innerCorners,
                  borderSide: BorderSide(color: look.palette.border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: look.innerCorners,
                  borderSide: BorderSide(color: look.palette.border))),
          onChanged: (value) {
                                final int? inputQty = int.tryParse(value);
                                final int min =
                                    widget.product!.minimumOrderQty ?? 1;
                                final bool isDigital =
                                    widget.product!.productType == "digital";

                                if (inputQty == null || inputQty < 1) return;

                                if (inputQty < min) {
                                  final String current =
                                  details.quantity
                                      .toString();
                                  productQuantityController.text = current;
                                  productQuantityController.selection =
                                      TextSelection.fromPosition(
                                        TextPosition(offset: current.length),
                                      );
                                } else if (!isDigital && inputQty > stock) {
                                  showOverlaySnackBar(context,
                                      getTranslated('out_of_stock', context),
                                      snackBarType: SnackBarType.warning);
                                  final String fallback = min.toString();
                                  productQuantityController.text = fallback;
                                  productQuantityController.selection =
                                      TextSelection.fromPosition(
                                        TextPosition(offset: fallback.length),
                                      );
                                  details.setQuantity(min);
                                } else {
                                  details
                                      .setQuantity(inputQty);
                                }
                              }),
    );
  }

  /// What is left to ask for when nothing is left to sell: to be told when it is back.
  Widget _restock(CartModelBody cart, String variationType, bool isWaitedFor,
      List<int>? variationIndexes) {
    if (!context.read<AuthController>().isLoggedIn()) {
      return CustomButton(
          buttonText: getTranslated('request_restock', context),
          onTap: () {
            Navigator.of(context).pop();
            showCustomSnackBarWidget(
                getTranslated('to_request_the_restock', context), context,
                snackBarType: SnackBarType.warning);
          });
    }

    return CustomButton(
        isBorder: true,
        isLoading: context.watch<CartController>().addToCartLoading,
        buttonText: getTranslated(
            isWaitedFor ? 'restock_requested' : 'request_restock', context),
        onTap: isWaitedFor
            ? null
            : () => context.read<CartController>().restockRequest(cart, context,
                widget.product!.choiceOptions!, variationIndexes,
                variationType: variationType));
  }

  void _onTapBuyNow(
      CartModelBody cart,
      BuildContext context,
      List<ChoiceOptions> choices,
      List<int>? variationIndexes,
      Response<dynamic>? response) {
    if (_isSelectShippingMethod(response)) {
      List<ShippingMethodModel>? shippingMethodList = [];

      response?.data['shipping_method_list'].forEach((element) {
        shippingMethodList.add(ShippingMethodModel.fromJson(element));
      });

      showModalBottomSheet(
 context: Get.context!,
 isScrollControlled: true,
 backgroundColor: Colors.transparent,
 builder: (context) => ChooseShippingMethodDialog(shippingMethodList, cart,
                choices, variationIndexes, _navigateToCheckoutScreen));
    } else {
      CartModel cart = CartModel.fromJson(response?.data['cart']);
      _navigateToCheckoutScreen(context, cart, 0);
    }
  }

  bool _isSelectShippingMethod(Response<dynamic>? response) =>
      response?.data['status'] == 2;

  void _navigateToCheckoutScreen(
      BuildContext context, CartModel cart, double shippingCost) {
    final double discount = cart.discount! * cart.quantity!;
    final double amount = (cart.price! - cart.discount!) * cart.quantity!;
    final int totalQuantity = cart.quantity ?? 0;
    final bool hasPhysical = cart.productType == "physical";
    double tax = 0.0;
    double shippingAmount = (shippingCost + cart.shippingCost!);

    if (cart.taxModel == "exclude") {
      tax += cart.tax! * cart.quantity!;
    }

    if (cart.freeDeliveryOrderAmount != null) {
      shippingAmount =
          shippingAmount - cart.freeDeliveryOrderAmount!.shippingCostSaved!;
    }

    RouterHelper.getCheckoutScreenRoute(
      action: RouteAction.push,
      cartList: [cart],
      fromProductDetails: false,
      totalOrderAmount: amount,
      shippingFee: shippingAmount,
      discount: discount,
      tax: tax,
      sellerId: null,
      onlyDigital: !hasPhysical,
      hasPhysical: hasPhysical,
      quantity: totalQuantity,
    );
  }
}

/// The two ways to buy, at the foot of the sheet of a look. The one that was tapped shows how its
/// request is going; the other waits, so one tap is one request.
class _OrderButtons extends StatelessWidget {
  const _OrderButtons({
    required this.look,
    required this.isInCart,
    required this.onBuyNow,
    required this.onAddToCart,
  });

  final LavkooLook look;
  final bool isInCart;
  final Future<bool?> Function() onBuyNow;
  final Future<bool?> Function() onAddToCart;

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<CartController>().addToCartLoading;
    final failed = getTranslated('try_again', context);

    return Row(children: [
          Expanded(
            child: LavkooOrderButton(
              look: look,
              label: getTranslated('buy_now', context) ?? '',
              failedLabel: failed,
              isQuiet: true,
              isBusy: isBusy,
              onOrder: onBuyNow,
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(
            child: LavkooOrderButton(
              look: look,
              label: getTranslated(
                      isInCart ? 'update_cart' : 'add_to_cart', context) ??
                  '',
              doneLabel: getTranslated('added_to_cart', context),
              failedLabel: failed,
              isBusy: isBusy,
              onOrder: onAddToCart,
            ),
          ),
        ]);
  }
}

class QuantityButton extends StatelessWidget {
  final bool isIncrement;
  final int? quantity;
  final bool isCartWidget;
  final int? stock;
  final int? minimumOrderQuantity;
  final bool digitalProduct;

  const QuantityButton({
    super.key,
    required this.isIncrement,
    required this.quantity,
    required this.stock,
    this.isCartWidget = false,
    required this.minimumOrderQuantity,
    required this.digitalProduct,
  });

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isAtEnd = isIncrement
        ? quantity! >= (stock ?? 0) && !digitalProduct
        : quantity == 1;

    return Semantics(
      button: true,
      label: isIncrement ? '+' : '−',
      excludeSemantics: true,
      child: Material(
        color: isAtEnd
            ? palette.surfaceAlt
            : isIncrement
                ? palette.primary
                : palette.surfaceAlt,
        borderRadius: look.innerCorners,
        child: InkWell(
          borderRadius: look.innerCorners,
          onTap: () {
          if (!isIncrement && quantity! > 1) {
            if (quantity! > minimumOrderQuantity!) {
              Provider.of<ProductDetailsController>(context, listen: false)
                  .setQuantity(quantity! - 1);
            } else {
              showCustomSnackBarWidget(
                  getTranslated('minimum_quantity_is', context), context,
                  snackBarType: SnackBarType.warning);
            }
          } else if (isIncrement && quantity! >= stock! && !digitalProduct) {
            showCustomSnackBarWidget(
                getTranslated('out_of_stock', context), context,
                snackBarType: SnackBarType.warning);
          } else if (isIncrement && quantity! < stock! || digitalProduct) {
            Provider.of<ProductDetailsController>(context, listen: false)
                .setQuantity(quantity! + 1);
          }
        },
          child: SizedBox.square(
            dimension: 46,
            child: Icon(isIncrement ? Icons.add_rounded : Icons.remove_rounded,
                size: 22,
                color: isAtEnd
                    ? palette.mutedText
                    : isIncrement
                        ? palette.onPrimary
                        : palette.text),
          ),
        ),
      ),
    );
  }
}

/// One thing the product differs in, and what of it is chosen.
class _Kind extends StatelessWidget {
  const _Kind({required this.name, required this.children});

  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              style: textBold.copyWith(
                  fontSize: 15, color: LavkooLook.of(context).palette.text)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ]),
      );
}
