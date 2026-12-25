import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/discount_tag_widget.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class RestockListItemWidget extends StatelessWidget {
  final Product? product;
  final double? ratting;
  final Data? data;
  final int index;
  const RestockListItemWidget(
      {super.key, this.product, this.ratting, this.data, required this.index});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final hasDiscount = (product?.discount ?? 0) > 0;
    final variant = data?.variant ?? '';

    return LavkooPanel(
      padding: const EdgeInsets.all(12),
      onTap: () {
        RouterHelper.getProductDetailsRoute(
            action: RouteAction.push,
            productId: product?.id,
            slug: product?.slug);
      },
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          ClipRRect(
            borderRadius: look.innerCorners,
            child: CustomImageWidget(
                image: product?.thumbnailFullUrl?.path ?? '',
                height: 96,
                width: 96,
                fit: BoxFit.cover),
          ),
          if (product case final product? when hasDiscount)
            DiscountTagWidget(
                productModel: product,
                positionedTop: 6,
                positionedLeft: 6,
                positionedRight: 6),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product?.name ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.45, color: palette.text)),
            if (variant.isNotEmpty)
              Text('${getTranslated('variant', context)!}: $variant',
                  style: textRegular.copyWith(
                      fontSize: 13, height: 1.6, color: palette.mutedText)),
            if (ratting! > 0)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded,
                    color: BrandColors.star, size: 17),
                const SizedBox(width: 3),
                Text(ratting!.toStringAsFixed(1),
                    style:
                        textBold.copyWith(fontSize: 13, color: palette.text)),
                Text(' (${product?.reviewCount.toString()})',
                    style: textRegular.copyWith(
                        fontSize: 13, color: palette.mutedText)),
              ]),
            const SizedBox(height: 6),
            Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                      PriceConverter.convertPrice(context, product?.unitPrice,
                          discountType: product?.discountType,
                          discount: product?.discount),
                      style:
                          textBold.copyWith(fontSize: 16, color: palette.text)),
                  if (hasDiscount)
                    CrossedOutText(
                        PriceConverter.convertPrice(
                            context, product?.unitPrice),
                        style: textRegular.copyWith(
                            fontSize: 13,
                            color: palette.mutedText)),
                ]),
          ]),
        ),
        IconButton(
          tooltip: getTranslated('remove', context),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: Icon(Icons.close_rounded, size: 20, color: palette.mutedText),
          onPressed: () async {
            showDialog(
                context: context, builder: (ctx) => const CustomLoaderWidget());
            await Provider.of<RestockController>(context, listen: false)
                .deleteRestockProduct(data!.id.toString(), '', index);
            Navigator.of(Get.context!).pop();
          },
        ),
      ]),
    );
  }
}
