import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/product_signs.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/color_helper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The parts a product is told by where a page shows it in a shape of its own and not on the card of the shop: its photograph, who makes it
/// and what it is called, what others gave it, and what it costs.

/// The photograph, cut to an outline of the page. Touched, it grows into the stage of the product's own page. The heart lies on its upper
/// corner, what the merchant wrote for its cards stands at its foot, and so does that it is sold out.
///
/// It is as large as the place it is given.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto(
    this.product, {
    super.key,
    required this.photo,
    required this.place,
    this.outline = const NicheOutline(),
    this.seller,
    this.heart,
    this.foot = 0,
    this.hasSigns = true,
    this.picture,
  });

  final Product product;

  /// The address of another photograph of it than the first, such as that of a picked shade.
  final String? picture;

  /// Marks what flies to the basket.
  final GlobalKey photo;

  /// Names the page, so that the same product on another one is another photograph.
  final String place;
  final PaneOutline outline;

  /// The shop whose page this is, to which a sign-in for the heart leads back.
  final SellerNavigationModel? seller;

  /// Another one than the heart that adds and takes away.
  final Widget? heart;

  /// How much of its foot the page puts something of its own over.
  final double foot;

  /// Whether it wears the signs of its merchant. A small photograph has no room for them: its page says them beside it.
  final bool hasSigns;

  /// Of a photograph with room for one sign only.
  static const double _narrow = 190;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isGone = ProductWidget.isSoldOut(product);
    final tag = WayToProduct.tagOf(product, place);

    return Stack(fit: StackFit.expand, children: [
      LavkooPress(
        onTap: () => WayToProduct.go(product, tag: tag),
        outline: outline,
        label: product.name,
        child: LavkooWindow(
          outline: outline,
          child: Opacity(
            opacity: isGone ? .5 : 1,
            child: SharedPhoto(
              key: photo,
              tag: tag,
              child: CustomImageWidget(
                  image: picture ?? product.thumbnailFullUrl?.path ?? ''),
            ),
          ),
        ),
      ),
      PositionedDirectional(
        start: 8,
        end: 8,
        bottom: 10 + foot,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasSigns)
              if (ProductSigns.of(context, look, product) case final signs?)
                LayoutBuilder(
                  builder: (context, room) =>
                      room.maxWidth < _narrow ? signs.onNarrow : signs,
                ),
            if (isGone)
              Center(
                child: LavkooTag(getTranslated('out_of_stock', context) ?? '',
                    color: look.palette.surface, ink: look.palette.text),
              ),
          ],
        ),
      ),
      PositionedDirectional(
        end: 0,
        top: 0,
        child: heart ??
            FavouriteButtonWidget(
                sellerNavigationModel: seller,
                backgroundColor: look.palette.surface,
                productId: product.id),
      ),
    ]);
  }
}

/// A way to the page of a product, for all that is told of it: a finger need not find the photograph. A button within keeps its own touch.
class WayToProduct extends StatelessWidget {
  const WayToProduct(
    this.product, {
    super.key,
    required this.tag,
    this.isFromWishList = false,
    required this.child,
  });

  final Product product;

  /// Of the [SharedPhoto] beside it, which goes over to the page.
  final String tag;
  final bool isFromWishList;
  final Widget child;

  /// What a [ProductPhoto] in this [place] is tagged with.
  static String tagOf(Product product, String place) => '$place-${product.id}';

  static void go(Product product,
          {required String tag, bool isFromWishList = false}) =>
      RouterHelper.getProductDetailsRoute(
          action: RouteAction.push,
          productId: product.id,
          slug: product.slug,
          heroTag: tag,
          image: product.thumbnailFullUrl?.path,
          isFromWishList: isFromWishList);

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The photograph is read out as this way already.
        excludeFromSemantics: true,
        onTap: () => go(product, tag: tag, isFromWishList: isFromWishList),
        child: child,
      );
}

/// Who makes a product, on a line of its own, and what it is called; and what others gave it, where anybody did.
class ProductWords extends StatelessWidget {
  const ProductWords(
    this.product, {
    super.key,
    this.size = 14.5,
    this.maxLines = 2,
    this.hasRating = true,
    this.isCentred = false,
    this.ink,
  });

  final Product product;

  /// Of its name.
  final double size;
  final int maxLines;
  final bool hasRating;
  final bool isCentred;

  /// Of all of them, where they stand on a ground of its own colour.
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final maker = makerOf(context, product);
    final rating = product.averageRating ?? 0;
    final reviews = product.reviewCount ?? 0;

    return Column(
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (maker.isNotEmpty)
          Text(maker,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: directionOf(maker),
              style: textMedium.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  color: ink ?? look.garden.sandText)),
        LavkooName(withoutMaker(product.name ?? '', maker),
            maxLines: hasLargeLetters(context) ? maxLines + 1 : maxLines,
            isCentred: isCentred,
            style: textBold.copyWith(
                fontSize: size, height: 1.4, color: ink ?? look.palette.text)),
        if (hasRating && rating > 0)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: LavkooRated(average: rating, reviews: reviews, ink: ink),
          ),
      ],
    );
  }

  /// The maker a product came with, or the one the shop's list of makers holds under its number.
  static String makerOf(BuildContext context, Product product) =>
      product.brand?.name ??
      context.watch<BrandController?>()?.makerOf(product.brandId)?.name ??
      '';
}

/// What a product costs today and, where something is taken off, what it cost before and how much that is.
class ProductPrice extends StatelessWidget {
  const ProductPrice(
    this.product, {
    super.key,
    this.size = 21,
    this.hasSaving = true,
    this.isCentred = false,
    this.isLevel = false,
    this.color,
    this.photo,
    this.shade,
  });

  final Product product;
  final double size;

  /// The code of the shade that was picked beside it, which goes along into the bag.
  final String? shade;

  /// Marks the photograph that flies into the bag. With it the round button that puts the product there stands beside the price, unless it
  /// is sold out.
  final GlobalKey? photo;

  /// Off where the place around it tells the saving in its own way.
  final bool hasSaving;
  final bool isCentred;

  /// Whether others stand beside it, whose prices and buttons are on the same lines.
  final bool isLevel;
  final Color? color;

  static const double _button = 48;

  @override
  Widget build(BuildContext context) {
    // Prices are written in the currency the settings carry, and are written again when it changes.
    context.watch<SplashController>();
    final saving = ProductWidget.savingOf(product);

    return LavkooPrice(
      ProductWidget.sellingPrice(context, product),
      size: size,
      isCentred: isCentred,
      hasFormerAbove: isLevel,
      color: color ?? LavkooLook.of(context).palette.text,
      formerColor: color?.withValues(alpha: .78),
      former: saving == null
          ? null
          : PriceConverter.convertPrice(context, product.unitPrice),
      saving: hasSaving ? saving : null,
      button: switch (photo) {
        final photo? when !ProductWidget.isSoldOut(product) =>
          OrderRoundButton(product: product, photo: photo, shade: shade),
        // The room of the button that its neighbours have.
        _ when isLevel && photo != null =>
          const SizedBox.square(dimension: _button),
        _ => null,
      },
    );
  }
}

/// The shades of a product, told or offered the way the look of the shop has it on its cards. There is nothing where there is no choice.
class ProductShades extends StatelessWidget {
  const ProductShades(this.product,
      {super.key,
      required this.picked,
      required this.onPick,
      required this.onMore,
      this.ink});

  final Product product;
  final String? picked;
  final ValueChanged<String?> onPick;

  /// Opens all of them.
  final VoidCallback onMore;

  /// Of the words, where they stand on a ground of its own colour.
  final Color? ink;

  /// The photograph of the [picked] one, where the shop has it.
  static String? photoOf(Product product, String? picked) => product.colors
      ?.where((color) => color.code == picked)
      .firstOrNull
      ?.picture;

  @override
  Widget build(BuildContext context) {
    final shades = LavkooLook.of(context).components.shades;
    if (!ProductWidget.offersShades(product) || shades == LookShades.none) {
      return const SizedBox.shrink();
    }

    return shades == LookShades.pick
        ? LavkooShadePicker(
            shades: product.colors!,
            picked: picked,
            onPick: onPick,
            onMore: onMore)
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: LavkooShades(isBare: true, ink: ink, [
              for (final color in product.colors!)
                ColorHelper.hexCodeToColor(color.code),
            ]),
          );
  }
}
