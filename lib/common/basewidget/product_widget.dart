import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/product_signs.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/helper/color_helper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/cart_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';

/// The compositions one product card can take.
///
/// Not one layout with different corners: `standard` is the vertical commerce card, `large`
/// gives a featured product more type and a two-line name, and `horizontal` reads as a row —
/// image beside text — for list-style sections where scanning beats browsing.
enum ProductCardStyle { standard, large, horizontal, compact }

class ProductWidget extends StatefulWidget {
  final Product productModel;
  final int productNameLine;
  final double? margin;
  final SellerNavigationModel? sellerNavigationModel;
  final String? heroTag;

  /// The theme builder's per-section add_to_cart toggle; everywhere else the button stays.
  final bool showCartButton;

  /// Whether the line above the name tells the brand, and what customers gave the product. A
  /// section about one product lets its merchant leave either out; everywhere else both stand.
  final bool showBrand;
  final bool showRating;

  final ProductCardStyle style;
  const ProductWidget(
      {super.key,
        required this.productModel,
        this.productNameLine = 1,
        this.margin,
        this.sellerNavigationModel,
        this.heroTag,
        this.showCartButton = true,
        this.showBrand = true,
        this.showRating = true,
        this.style = ProductCardStyle.standard});

  /// What [product] is sold for, with whatever is taken off it, as its card writes it.
  static String sellingPrice(BuildContext context, Product product) {
    final clearance = product.clearanceSale;
    final isCleared = (clearance?.discountAmount ?? 0) > 0;

    return PriceConverter.convertPrice(
      context,
      product.unitPrice,
      discountType: isCleared ? clearance?.discountType : product.discountType,
      discount: isCleared ? clearance?.discountAmount : product.discount,
    );
  }

  @override
  State<ProductWidget> createState() => _ProductWidgetState();
}

class _ProductWidgetState extends State<ProductWidget> {
  final GlobalKey productImageKey = GlobalKey();

  /// The code of the shade picked on this card. It goes along into the sheet of the basket.
  String? _shade;

  @override
  void didUpdateWidget(ProductWidget old) {
    super.didUpdateWidget(old);
    if (old.productModel.id != widget.productModel.id) _shade = null;
  }

  @override
  Widget build(BuildContext context) {
    final String finalHeroTag =
        widget.heroTag ?? 'product-image-${widget.productModel.id}-$hashCode';
    final bool outOfStock = (widget.productModel.currentStock ?? 0) == 0 &&
        widget.productModel.productType == 'physical';

    final look = LavkooLook.of(context);
    return _worn(context, look, finalHeroTag, outOfStock);
  }

  /// The same product, prices, heart and basket in the shop's look.
  Widget _worn(BuildContext context, LavkooLook look, String heroTag,
      bool outOfStock) {
    // Prices are written in the currency the settings carry, and are written again when it changes.
    context.watch<SplashController>();
    final isRow = widget.style == ProductCardStyle.horizontal;
    final percentOff = _discountPercent();

    return Padding(
      padding:
      EdgeInsets.all(widget.margin ?? Dimensions.paddingSizeExtraSmall),
      child: LavkooProductCard(
        look: look,
        heroTag: heroTag,
        photoKey: productImageKey,
        photo: _photoOfShade ?? '${widget.productModel.thumbnailFullUrl?.path}',
        name: widget.productModel.name ?? '',
        meta: _metaLine(context),
        isRated:
            _average != null,
        price: ProductWidget.sellingPrice(context, widget.productModel),
        oldPrice: hasDiscount()
            ? PriceConverter.convertPrice(
            context, widget.productModel.unitPrice)
            : null,
        saving: percentOff == null ? null : '−$percentOff%',
        badge: _wornBadge(context, percentOff),
        shades: [
          for (final color in widget.productModel.colors ?? const [])
            ColorHelper.hexCodeToColor(color.code),
        ],
        morePhotos: look.components.cardPictures == LookCardPictures.swipe
            ? _morePhotos
            : const [],
        shadePicker: _shadePicker(context, look, outOfStock),
        signs: ProductSigns.of(context, look, widget.productModel),
        isSoldOut: outOfStock,
        keepsActionRoom: widget.showCartButton,
        isLarge: widget.style == ProductCardStyle.large,
        isCompact: widget.style == ProductCardStyle.compact,
        isRow: isRow,
        heart: FavouriteButtonWidget(
          sellerNavigationModel: widget.sellerNavigationModel,
          backgroundColor: look.palette.surface,
          productId: widget.productModel.id,
        ),
        action: !widget.showCartButton ||
                outOfStock && !look.components.tellsWhenBack
            ? null
            : isRow
            ? IconButton(
          tooltip: getTranslated(
              outOfStock ? 'request_restock' : 'add_to_cart', context),
          color: look.palette.primary,
          onPressed: () => _openCartSheet(context),
          icon: Icon(
              outOfStock
                  ? Icons.notifications_none_rounded
                  : Icons.add_shopping_cart_rounded,
              size: 20),
        )
            : outOfStock
            // The sheet asks for it, with the choice that is waited for and the sign-in it needs.
            ? _wornAction(look, getTranslated('request_restock', context) ?? '',
                icon: const Icon(Icons.notifications_none_rounded),
                isQuiet: true)
            : _addStates(context, look: look),
        onTap: () => RouterHelper.getProductDetailsRoute(
          action: RouteAction.push,
          productId: widget.productModel.id,
          slug: widget.productModel.slug,
          heroTag: heroTag,
          image: widget.productModel.thumbnailFullUrl?.path,
        ),
      ),
    ).animateCardEntrance();
  }

  String? get _photoOfShade => widget.productModel.colors
      ?.where((color) => color.code == _shade)
      .firstOrNull
      ?.picture;

  List<String> get _morePhotos => {
        for (final photo in widget.productModel.imagesFullUrl ?? const [])
          if (photo.status == 200 &&
              photo.key != widget.productModel.thumbnailFullUrl?.key)
            if (photo.path case final String path) path,
      }.take(4).toList();

  /// One shade is no choice, and what is sold out offers none.
  Widget? _shadePicker(BuildContext context, LavkooLook look, bool outOfStock) {
    final shades = widget.productModel.colors ?? const <ProductColors>[];
    if (look.components.shades != LookShades.pick ||
        shades.length < 2 ||
        outOfStock) {
      return null;
    }

    return LavkooShadePicker(
      look: look,
      shades: shades,
      picked: _shade,
      onPick: (shade) => setState(() => _shade = shade),
      onMore: () => _openCartSheet(context),
    );
  }

  (String, BadgeRole)? _wornBadge(BuildContext context, int? percentOff) {
    if (percentOff != null) return ('−$percentOff%', BadgeRole.saving);
    // A section of the theme wears no more than the website's own card does.
    if (!SectionBoundary.isAround(context) && _isNewArrival()) {
      return (getTranslated('new_badge', context) ?? '', BadgeRole.fresh);
    }
    return null;
  }



  /// What customers gave it, where the card tells it and the shop knows it.
  double? get _average => widget.showRating &&
          (widget.productModel.reviewCount ?? 0) > 0
      ? widget.productModel.averageRating
      : null;

  /// «★ 4.8 (214) · BRAND», «BRAND» alone when unreviewed, or nothing.
  String _metaLine(BuildContext context) {
    final int reviews = widget.productModel.reviewCount ?? 0;
    final average = _average;
    final String? brandName =
        widget.showBrand ? _brandName(context) : null;
    final bool hasBrand = brandName?.isNotEmpty ?? false;
    if (average != null) {
      final String rating =
          '${average.toStringAsFixed(1)} (${PriceConverter.longToShortPrice(reviews.toDouble(), withDecimalPoint: false)})';
      return hasBrand ? '$rating · $brandName' : rating;
    }
    return hasBrand ? brandName! : '';
  }



  /// The brand the product came with, or the one the shop's list of brands holds under its number.
  String? _brandName(BuildContext context) {
    final named = widget.productModel.brand?.name;
    final id = widget.productModel.brandId;
    if (named != null || id == null) return named;

    return context
        .watch<BrandController?>()
        ?.brandModel
        ?.brands
        ?.where((brand) => brand.id == id)
        .firstOrNull
        ?.name;
  }

  bool _isNewArrival() {
    final created = DateTime.tryParse(widget.productModel.createdAt ?? '');
    if (created == null) return false;
    return DateTime.now().difference(created).inDays <= 30;
  }

  /// The approved add states: gradient «أضف» when the product is not in the
  /// cart, the quantity stepper for a simple product already there, and an
  /// outlined «✔ في السلة» chip for a variation product whose line is edited
  /// through the cart sheet. Same guards as the cart screen's own buttons.
  Widget _addStates(BuildContext context, {required LavkooLook look}) {
    return Consumer<CartController>(builder: (context, cart, _) {
      final int index = cart.cartList
          .indexWhere((item) => item.productId == widget.productModel.id);
      if (index == -1) {
        return _wornAction(look, getTranslated('add_to_cart', context) ?? '',
            icon: const Icon(Icons.shopping_bag_outlined), isQuiet: true);
      }

      final CartModel item = cart.cartList[index];
      // digitalVariation is never populated by Product.fromJson, so a digital
      // product with variants is recognised by its type instead.
      final bool hasVariations =
          (widget.productModel.colors?.isNotEmpty ?? false) ||
              (widget.productModel.choiceOptions?.isNotEmpty ?? false) ||
              (widget.productModel.variation?.isNotEmpty ?? false) ||
              widget.productModel.productType == 'digital';

      if (hasVariations) {
        return _wornAction(look, getTranslated('in_cart', context) ?? '',
              icon: const Icon(Icons.check_rounded), isQuiet: true);
      }

      final int quantity = item.quantity ?? 1;
      // minimum_order_quantity never reaches CartModel from JSON — the cart
      // screen's own source is productInfo, so the stepper reads the same.
      final int minQty = item.productInfo?.minimumOrderQty ?? 1;
      final int? maxQty =
          item.maxQuantity ?? item.productInfo?.totalCurrentStock;
      final bool digital = item.productType != 'physical';
      // A tap during an in-flight update would race the stale index.
      final bool busy =
          (item.increment ?? false) || (item.decrement ?? false);

      void less() {
        if (busy) return;
        // The list re-indexes on every cart refresh: resolve this row's
        // position now, not at build time.
        final int live =
        cart.cartList.indexWhere((row) => row.id == item.id);
        if (live == -1) return;
        if (quantity > minQty) {
          cart.updateCartProductQuantity(
              item.id, quantity - 1, context, false, live);
        } else {
          cart.removeFromCartAPI(item.id, live);
        }
      }

      void more() {
        if (busy) return;
        final int live =
        cart.cartList.indexWhere((row) => row.id == item.id);
        if (live == -1) return;
        if (digital || maxQty == null || quantity < maxQty) {
          cart.updateCartProductQuantity(
              item.id, quantity + 1, context, true, live);
        } else {
          showCustomSnackBarWidget(
              getTranslated('out_of_stock', context), context,
              snackBarType: SnackBarType.warning);
        }
      }

      return LavkooStepper(
          look: look,
          quantity: quantity,
          isRemoving: quantity <= minQty,
          isBusy: busy,
          onLess: less,
          onMore: more,
        );
    });
  }

  /// A button 42 high in a row where a finger has 48.
  Widget _wornAction(LavkooLook look, String label,
      {Widget? icon, bool isQuiet = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => _openCartSheet(context),
        child: Center(
          child: LavkooButton(
            look: look,
            label: label,
            icon: icon,
            isQuiet: isQuiet,
            height: 42,
            fontSize: 13.5,
            onTap: () => _openCartSheet(context),
          ),
        ),
      );

  /// The saving as the reference apps speak it: "-42%" beside the price. A flat discount is
  /// expressed against the unit price; a nonsensical result (0% or 100%+) shows nothing.
  int? _discountPercent() {
    final double price = (widget.productModel.unitPrice ?? 0).toDouble();
    final clearance = widget.productModel.clearanceSale;
    final bool clearanceWins = (clearance?.discountAmount ?? 0) > 0;
    final double amount =
    ((clearanceWins ? clearance?.discountAmount : widget.productModel.discount) ?? 0)
        .toDouble();
    final String? type = clearanceWins
        ? clearance?.discountType
        : widget.productModel.discountType;
    if (amount <= 0 || price <= 0) return null;
    final double percent = (type == 'percent' || type == 'percentage')
        ? amount
        : (amount / price) * 100;
    final int rounded = percent.round();
    return (rounded > 0 && rounded <= 99) ? rounded : null;
  }

  /// يمنع فتح أكثر من نافذة عند الضغط المتكرر على زر "أضف"
  bool _openingCartSheet = false;

  Future<void> _openCartSheet(BuildContext context) async {
    if (_openingCartSheet) return;
    _openingCartSheet = true;

    // نحفظ الـ Navigator قبل أي انتظار: إذا اختفى هذا المنتج من القائمة أثناء التحميل
    // يبقى بإمكاننا إغلاق مؤشر التحميل، فلا تعلق الشاشة عليه.
    final NavigatorState navigator = Navigator.of(context);
    final detailsController = Provider.of<ProductDetailsController>(context, listen: false);
    bool loaderOpen = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      // Back during the fetch must dismiss the loader, not the listing.
      builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
    ).whenComplete(() => loaderOpen = false);

    ProductDetailsModel? product;
    try {
      // جلب مستقل لا يغيّر صفحة التفاصيل المفتوحة (كان سبب تعليق التحميل)
      product = await detailsController.fetchProductForCartSheet(widget.productModel.slug.toString());
    } catch (e) {
      debugPrint('Quick add fetch failed: $e');
    } finally {
      if (loaderOpen && navigator.mounted) navigator.pop();
      _openingCartSheet = false;
    }

    final BuildContext sheetContext = context.mounted ? context : navigator.context;
    if (!sheetContext.mounted) return;

    // نتأكد أن المنتج الذي وصل هو نفسه الذي ضغط عليه المستخدم
    if (product == null || product.id != widget.productModel.id) {
      showCustomSnackBarWidget(getTranslated('product_not_found', sheetContext) ?? '', sheetContext,
          snackBarType: SnackBarType.error);
      return;
    }

    final ProductDetailsModel sheetProduct = product;
    showModalBottomSheet(
      context: sheetContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (con) => CartBottomSheetWidget(
        product: sheetProduct,
        color: _shade,
        callback: () {
          if (Navigator.of(con).canPop()) {
            Navigator.of(con).pop();
          }
          final BuildContext msgContext = Get.context ?? con;
          showCustomSnackBarWidget(getTranslated('added_to_cart', msgContext)!, msgContext,
              snackBarType: SnackBarType.success);
          // By now the server has it in the cart.
          flyToBasket(productImageKey,
                '${widget.productModel.thumbnailFullUrl?.path}');
        },
      ),
    );
  }

  bool hasDiscount() =>
      (widget.productModel.discount != null &&
          widget.productModel.discount! > 0) ||
          (widget.productModel.clearanceSale?.discountAmount ?? 0) > 0;
}
