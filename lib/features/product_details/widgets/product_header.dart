import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What lies over the head of a product's page: the way back, the way to pass it on, and the
/// basket. Over the stage they are plates of night glass; once the stage is read past they gather
/// into the header of the look, with the product's name in it.
class ProductHeader extends StatelessWidget {
  const ProductHeader({
    super.key,
    required this.scroll,
    required this.name,
    required this.onBack,
    this.onShare,
    this.stage,
  });

  final ScrollController scroll;
  final String name;
  final VoidCallback onBack;
  final VoidCallback? onShare;

  /// How high the stage under it is, or null where the page begins with something else.
  final double? stage;

  static const double _row = 48;

  /// Over how much of the way it gathers.
  static const double _way = 44;

  @override
  Widget build(BuildContext context) {
    final least = MediaQuery.viewPaddingOf(context).top + LavkooGallery.header;
    final from = stage == null ? 0.0 : stage! - least - _way;

    return AnimatedBuilder(
      animation: scroll,
      builder: (context, _) {
        final offset = scroll.hasClients ? scroll.offset : 0.0;
        return _worn(context, ((offset - from) / _way).clamp(0.0, 1.0));
      },
    );
  }

  Widget _worn(BuildContext context, double gathered) {
    final look = LavkooLook.of(context);
    final top = MediaQuery.viewPaddingOf(context).top;
    final isNight = stage != null && gathered < .5;
    final isCapsule = look.components.header == LookHeader.capsule;
    final inset = isCapsule ? 8 * gathered : 0.0;
    final brightness = isNight ? Brightness.dark : look.brightness;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: brightness,
      ),
      child: SizedBox(
        height: top + LavkooGallery.header,
        child: Stack(children: [
          if (isCapsule)
            Positioned.fill(child: LavkooGroundPatch(strength: gathered)),
          Positioned(
            left: inset,
            right: inset,
            top: isCapsule ? top + 1 : 0,
            bottom: isCapsule ? 1 : 0,
            child: LavkooGlass(
              look: look,
              place: GlassPlace.header,
              strength: gathered,
              corners: isCapsule ? null : BorderRadius.zero,
              child: const SizedBox.expand(),
            ),
          ),
          PositionedDirectional(
            start: 12,
            end: 12,
            bottom: 5,
            height: _row,
            child: isNight
                ? LavkooNight(child: _buttons(gathered))
                : _buttons(gathered),
          ),
        ]),
      ),
    );
  }

  Widget _buttons(double gathered) => Builder(
        builder: (context) => Row(children: [
          LavkooRoundGlass(
            icon: Icons.arrow_back_ios_new_rounded,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            size: _plate,
            onTap: onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ExcludeSemantics(
              excluding: gathered < .5,
              child: Opacity(
                opacity: ((gathered - .5) * 2).clamp(0, 1),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: directionOf(name),
                  textAlign: beginningOf(context),
                  style: textBold.copyWith(
                      fontSize: 15.5,
                      color: LavkooLook.of(context).palette.text),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (onShare case final onShare?)
            LavkooRoundGlass(
              icon: Icons.ios_share_rounded,
              label: getTranslated('share', context) ?? '',
              size: _plate,
              onTap: onShare,
            ),
          const _Basket(),
        ]),
      );

  static const double _plate = 42;
}

/// The basket, with how many products are in it: what is ordered on the page flies here.
class _Basket extends StatelessWidget {
  const _Basket();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final count =
        context.select<CartController, int>((cart) => cart.cartList.length);
    final label = getTranslated('cart', context) ?? '';

    return Stack(children: [
      LavkooRoundGlass(
        label: count == 0 ? label : '$label $count',
        size: ProductHeader._plate,
        onTap: () => RouterHelper.getCartScreenRoute(action: RouteAction.push),
        child: BasketMark(
          child: Icon(Icons.shopping_bag_outlined,
              size: 21, color: LavkooRoundGlass.plateInk(look, isLit: false)),
        ),
      ),
      if (count > 0)
        PositionedDirectional(
            top: 0,
            end: 0,
            child: IgnorePointer(child: LavkooCountMark(count))),
    ]);
  }
}
