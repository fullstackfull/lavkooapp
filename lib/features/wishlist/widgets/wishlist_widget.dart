import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/discount_tag_widget.dart';
import 'package:syriapharmacy/features/wishlist/domain/models/wishlist_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/wishlist/widgets/remove_from_wishlist_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

class WishListWidget extends StatelessWidget {
  final WishlistModel? wishlistModel;
  final int? index;
  const WishListWidget({super.key, this.wishlistModel, this.index});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final product = wishlistModel?.productFullInfo;
    final rating = double.tryParse('${product?.reviewsAvgRating}') ?? 0;
    final hasDiscount = (product?.discount ?? 0) > 0 ||
        (product?.clearanceSale?.discountAmount ?? 0) > 0;
    final isOut = (product?.currentStock ?? 0) < 1;
    void open() => RouterHelper.getProductDetailsRoute(
        action: RouteAction.push,
        productId: product?.id,
        slug: product?.slug,
        isFromWishList: true);

    return LavkooPanel(
      padding: const EdgeInsets.all(12),
      onTap: open,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 104,
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: look.innerCorners,
              child: Stack(fit: StackFit.expand, children: [
                Opacity(
                  opacity: isOut ? .5 : 1,
                  child: CustomImageWidget(
                      image: '${product?.thumbnailFullUrl?.path}'),
                ),
                if (hasDiscount && product != null)
                  DiscountTagWidget(
                      productModel: product,
                      positionedTop: 0,
                      topLeftBorderRadius: 0,
                      bottomRightBorderRadius: 10),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(product?.name ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textBold.copyWith(
                        fontSize: 14.5, height: 1.45, color: palette.text)),
              ),
              IconButton(
                tooltip: getTranslated('remove', context),
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.favorite_rounded,
                    size: 22, color: palette.accent),
                onPressed: () => showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    context: context,
                    builder: (_) => RemoveFromWishlistBottomSheet(
                        productId: product?.id, index: index)),
              ),
            ]),
            if (rating > 0)
              ShopFact(
                  icon: Icons.star_rounded,
                  isStar: true,
                  label:
                      '${rating.toStringAsFixed(1)} (${PriceConverter.longToShortPrice(product?.reviewCount?.toDouble() ?? 0, withDecimalPoint: false)})'),
            if (isOut)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: LavkooStatus(getTranslated('stock_out', context)!,
                    tone: LavkooTone.bad),
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CustomDirectionalityWidget(
                        child: Text(_getProductPrice(context),
                            style: tajawalHeavy.copyWith(
                                fontSize: 17, color: palette.primary)),
                      ),
                      if (hasDiscount && product?.unitPrice != null)
                        CustomDirectionalityWidget(
                          child: Text(
                              PriceConverter.convertPrice(
                                  context, product?.unitPrice),
                              style: textRegular.copyWith(
                                  fontSize: 13,
                                  color: palette.mutedText,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: palette.mutedText)),
                        ),
                    ]),
              ),
              IconButton.filled(
                tooltip: getTranslated('view_product', context),
                style: IconButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: palette.onPrimary,
                    minimumSize: const Size.square(44)),
                icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                onPressed: open,
              ),
            ]),
          ]),
        ),
      ]),
    );
  }

  String _getProductPrice(BuildContext context) {
    return PriceConverter.convertPrice(
      context,
      wishlistModel?.productFullInfo?.unitPrice,
      discountType:
          (wishlistModel?.productFullInfo?.clearanceSale?.discountAmount ?? 0) >
                  0
              ? wishlistModel?.productFullInfo?.clearanceSale?.discountType
              : wishlistModel?.productFullInfo?.discountType,
      discount:
          (wishlistModel!.productFullInfo?.clearanceSale?.discountAmount ?? 0) >
                  0
              ? wishlistModel?.productFullInfo?.clearanceSale?.discountAmount
              : wishlistModel?.productFullInfo?.discount,
    );
  }
}
