import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A product that is waited for: its picture in a niche with the bell that will ring, and the way to wait no longer.
class RestockListItemWidget extends StatefulWidget {
  final Data awaited;
  const RestockListItemWidget({super.key, required this.awaited});

  @override
  State<RestockListItemWidget> createState() => _RestockListItemWidgetState();
}

class _RestockListItemWidgetState extends State<RestockListItemWidget> {
  bool _isGoing = false;

  Future<void> _waitNoLonger() async {
    final restock = context.read<RestockController>();
    final index =
        restock.restockProductModel?.data?.indexOf(widget.awaited) ?? -1;
    if (_isGoing || index < 0) return;
    setState(() => _isGoing = true);
    await restock.deleteRestockProduct('${widget.awaited.id}', '', index);
    if (mounted) setState(() => _isGoing = false);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final product = widget.awaited.product;
    final variant = widget.awaited.variant ?? '';
    final hasDiscount = (product?.discount ?? 0) > 0;

    return LavkooPress(
      outline: RoundOutline(look.cardCorners),
      onTap: () => RouterHelper.getProductDetailsRoute(
          action: RouteAction.push,
          productId: product?.id,
          slug: product?.slug),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 12),
        child: Row(children: [
          _picture(product?.thumbnailFullUrl?.path ?? ''),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LavkooName(product?.name ?? '',
                      style: tajawalHeavy.copyWith(
                          fontSize: 16,
                          height: 1.45,
                          color: look.palette.text)),
                  if (variant.isNotEmpty)
                    Text(variant,
                        textDirection: directionOf(variant),
                        textAlign: beginningOf(context),
                        style: textRegular.copyWith(
                            fontSize: 14,
                            height: 1.6,
                            color: look.palette.mutedText)),
                  const SizedBox(height: 8),
                  Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        LavkooPrice(
                            PriceConverter.convertPrice(
                                context, product?.unitPrice,
                                discountType: product?.discountType,
                                discount: product?.discount),
                            size: 19),
                        if (hasDiscount)
                          LavkooFormerPrice(PriceConverter.convertPrice(
                              context, product?.unitPrice)),
                      ]),
                ]),
          ),
          SizedBox.square(
            dimension: 48,
            child: _isGoing
                ? const Center(child: LavkooRings(width: 30))
                : LavkooRoundGlass(
                    icon: Icons.notifications_off_outlined,
                    label: getTranslated('remove', context)!,
                    onTap: _waitNoLonger),
          ),
        ]),
      ),
    );
  }

  Widget _picture(String path) => SizedBox(
        width: 92,
        height: 108,
        child: Stack(clipBehavior: Clip.none, children: [
          LavkooNiche(
              width: 92,
              height: 108,
              child: CustomImageWidget(image: path, width: 92, height: 108)),
          const PositionedDirectional(
            end: -10,
            bottom: -4,
            child: LavkooStill(LavkooScene.bell, size: 44, hasHalo: false),
          ),
        ]),
      );
}
