import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_stepper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// One line of the basket: the product in its niche with the lamp that takes it along, what was
/// chosen of it, its price and how many. It slides aside to be taken out.
class CartLine extends StatelessWidget {
  const CartLine({
    super.key,
    required this.line,
    required this.index,
    required this.isPointedAt,
  });

  final CartModel line;

  /// Where it stands in the whole basket.
  final int index;

  /// Lit for a moment, when this line is what keeps the order from going on.
  final bool isPointedAt;

  static const Size _niche = Size(84, 104);

  /// How far the lamp on the corner of the niche stands over it.
  static const double _over = 12;

  String get _heroTag => 'cart-${line.id}';

  /// In the reader's language where the shop sent it.
  String get _name => line.productInfo?.name ?? line.name ?? '';

  bool get _isGone => line.isProductAvailable == 0;

  bool get _isShut =>
      (line.shop?.temporaryClose ?? false) ||
      (line.shop?.vacationStatus ?? false);

  int get _least => line.productInfo?.minimumOrderQty ?? 1;

  void _open() => RouterHelper.getProductDetailsRoute(
        action: RouteAction.push,
        productId: line.productId,
        slug: line.slug,
        heroTag: _heroTag,
        image: line.productInfo?.thumbnailFullUrl?.path,
      );

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final cart = context.watch<CartController>();
    final isLeaving = cart.isBeingTakenOut(line.id);
    void remove() => cart.removeFromCartAPI(line.id, index);

    return IgnorePointer(
      ignoring: isLeaving,
      child: AnimatedOpacity(
        duration: LavkooMotion.of(context).duration,
        opacity: isLeaving ? .4 : 1,
        child: Slidable(
          key: ValueKey('slide-${line.id}'),
          endActionPane: ActionPane(
            extentRatio: .26,
            motion: const ScrollMotion(),
            children: [
              SlidableAction(
                onPressed: (_) => remove(),
                backgroundColor: look.garden.backFill,
                foregroundColor: look.palette.error,
                icon: Icons.delete_outline_rounded,
                label: getTranslated('delete', context),
              ),
            ],
          ),
          child: AnimatedContainer(
            duration: LavkooMotion.of(context).duration,
            color: look.garden.warningFill
                .withValues(alpha: isPointedAt ? look.garden.warningFill.a : 0),
            padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _picture(context, cart),
              const SizedBox(width: 14),
              Expanded(child: _words(context, look, remove)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _picture(BuildContext context, CartController cart) {
    final isChosen = line.isChecked ?? false;

    return SizedBox(
      width: _niche.width + _over,
      height: _niche.height + _over,
      child: Stack(children: [
        PositionedDirectional(
          end: 0,
          bottom: 0,
          child: LavkooPress(
            onTap: _open,
            outline: const NicheOutline(),
            label: _name,
            child: AnimatedOpacity(
              duration: LavkooMotion.of(context).duration * .6,
              opacity: _isGone || !isChosen ? .45 : 1,
              child: LavkooNiche(
                width: _niche.width,
                height: _niche.height,
                child: SharedPhoto(
                  tag: _heroTag,
                  child: CustomImageWidget(
                    image: '${line.productInfo?.thumbnailFullUrl?.path}',
                    drawnWidth: _niche.width,
                  ),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: 0,
          top: 0,
          child: LavkooTick(
            label: _name,
            isChosen: isChosen,
            isAsking: cart.isBeingChosen(line.id),
            onTap: () => cart.addRemoveCartSelectedItem([line.id!], !isChosen),
          ),
        ),
      ]),
    );
  }

  Widget _words(BuildContext context, LavkooLook look, VoidCallback remove) {
    final palette = look.palette;
    final isOut = _isShut || _isGone || !(line.isChecked ?? false);
    final notes = [
      if (line.variant?.isNotEmpty ?? false) line.variant!,
      if (line.shippingType != 'order_wise')
        '${getTranslated('shipping_cost', context)}: '
            '${inOnePiece(PriceConverter.convertPrice(context, line.shippingCost))}',
    ];
    final troubles = [
      if (_isGone) getTranslated('not_available', context)!,
      if (!_isGone && CartGroup.isMoreThanThereIs(line))
        CartStepper.stockOf(context, line.productInfo?.totalCurrentStock ?? 0),
      if ((line.quantity ?? 0) < _least)
        '${getTranslated('minimum_order_quantity', context)} $_least',
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: LavkooPress(
              onTap: _open,
              outline: RoundOutline.all(8),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: LavkooName(
                  _name,
                  style: textBold.copyWith(
                      fontSize: 15.5,
                      height: 1.4,
                      color: isOut ? palette.mutedText : palette.text),
                ),
              ),
            ),
          ),
          // At the least quantity the minus takes the line out already.
          if ((line.quantity ?? 0) > _least)
            _TakeOut(label: getTranslated('delete', context)!, onTap: remove),
        ]),
        for (final note in notes)
          Text(note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textRegular.copyWith(
                  fontSize: 13, height: 1.6, color: palette.mutedText)),
        for (final trouble in troubles)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LavkooStatus(trouble, tone: LavkooTone.waiting),
            ),
          ),
        const SizedBox(height: 8),
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.start,
          overflowSpacing: 4,
          children: [
            _price(context, isOut ? palette.mutedText : palette.text),
            CartStepper(line: line, index: index),
          ],
        ),
      ]),
    );
  }

  Widget _price(BuildContext context, Color color) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((line.discount ?? 0) > 0)
            LavkooFormerPrice(PriceConverter.convertPrice(context, line.price),
                size: 13),
          LavkooMoney(
            PriceConverter.convertPrice(context, line.price,
                discount: line.discount, discountType: 'amount'),
            size: 20,
            color: color,
          ),
          if ((line.quantity ?? 1) > 1)
            Text(getTranslated('price_of_one', context)!,
                style: textRegular.copyWith(
                    fontSize: 13,
                    height: 1.3,
                    color: LavkooLook.of(context).palette.mutedText)),
        ],
      );
}

/// Takes a line out at once, however many of it there are.
class _TakeOut extends StatelessWidget {
  const _TakeOut({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Transform.translate(
        // Its finger's room reaches into the air over the line, and its drawing stands at the name.
        offset: const Offset(0, -12),
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          icon: Icon(Icons.close_rounded,
              size: 19, color: LavkooLook.of(context).palette.mutedText),
        ),
      );
}
