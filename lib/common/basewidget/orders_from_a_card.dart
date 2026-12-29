import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/cart_bottom_sheet_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Orders a product from a place that shows it small: the shop is asked for all of it, its sheet
/// comes up, and once it is in the basket its photograph flies there.
mixin OrdersFromACard<T extends StatefulWidget> on State<T> {
  bool _isAsking = false;
  int _refusals = 0;

  /// The shop is being asked for the product, and the button of the card says so.
  bool get isAsking => _isAsking;

  /// How often it answered that it has none to put into the basket.
  int get refusals => _refusals;

  /// [shade] is the code of the colour that was picked on the card, [photo] marks its photograph.
  Future<void> order(Product product,
      {required GlobalKey photo, String? shade}) async {
    if (_isAsking) return;
    setState(() => _isAsking = true);
    final (whole, trouble) = await _whole(product);
    if (!mounted) return;
    setState(() => _isAsking = false);

    // Whoever has gone on to another page meanwhile is not followed there by a sheet.
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    if (whole == null) {
      LavkooTouch.error();
      setState(() => _refusals++);
      showCustomSnackBarWidget(
          trouble ?? getTranslated('product_not_found', context), context,
          snackBarType: SnackBarType.error);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CartBottomSheetWidget(
        product: whole,
        color: shade,
        callback: () => _added(product, photo),
      ),
    );
  }

  /// All the shop knows of [product], or why it did not say it; neither where it has no such product
  /// any more. The page of a product that is open under this one is left as it is.
  Future<(ProductDetailsModel?, String?)> _whole(Product product) async {
    try {
      final answer = await context
          .read<ProductDetailsController>()
          .fetchProductForCartSheet('${product.slug}');
      final isIt = answer.product?.id == product.id;
      return (isIt ? answer.product : null, answer.trouble);
    } catch (error) {
      debugPrint('The sheet of a card was not answered: $error');
      return (null, null);
    }
  }

  static void _added(Product product, GlobalKey photo) {
    final page = Get.context;
    if (page == null) return;
    showCustomSnackBarWidget(getTranslated('added_to_cart', page), page,
        snackBarType: SnackBarType.success);
    flyToBasket(photo, '${product.thumbnailFullUrl?.path}');
  }
}

/// The round button of such a place: it adds the product, or tells that it is in the basket.
class OrderRoundButton extends StatefulWidget {
  const OrderRoundButton(
      {super.key, required this.product, required this.photo, this.shade});

  final Product product;

  /// Marks the photograph that flies to the basket.
  final GlobalKey photo;

  /// The code of the colour that was picked beside it.
  final String? shade;

  @override
  State<OrderRoundButton> createState() => _OrderRoundButtonState();
}

class _OrderRoundButtonState extends State<OrderRoundButton>
    with OrdersFromACard {
  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isInBasket = context.select<CartController, bool>((basket) =>
        basket.cartList.any((line) => line.productId == widget.product.id));

    return LavkooShake(
      refusals: refusals,
      child: LavkooRoundGlass(
        label: getTranslated(isInBasket ? 'in_cart' : 'add_to_cart', context) ??
            '',
        onTap: () =>
            order(widget.product, photo: widget.photo, shade: widget.shade),
        child: isAsking
            ? const LavkooRings(width: 24)
            : Icon(isInBasket ? Icons.check_rounded : Icons.add_rounded,
                size: 23,
                color: isInBasket ? look.garden.good : look.palette.text),
      ),
    );
  }
}
