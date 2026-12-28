import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_heart.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/wishlist/domain/models/wishlist_model.dart';
import 'package:syriapharmacy/features/wishlist/widgets/remove_from_wishlist_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

const double _nicheShape = .86;

/// One shelf of what a customer keeps: two products on a board, each in its niche, and under the
/// board what they are and what they cost today.
class WishListShelf extends StatefulWidget {
  const WishListShelf(
      {super.key,
      required this.wishes,
      this.first = 0,
      this.before = const {}});

  /// How many stand side by side.
  static const int places = 2;

  final List<WishlistModel> wishes;

  /// The place of the first of them, counted over all shelves.
  final int first;

  /// Where each product stood before. One that stands elsewhere now goes there from its old place.
  final Map<int?, int> before;

  @override
  State<WishListShelf> createState() => _WishListShelfState();
}

class _WishListShelfState extends State<WishListShelf> {
  final Map<int?, GlobalKey> _photos = {};

  @override
  Widget build(BuildContext context) {
    final standing = <Widget>[];
    final told = <Widget>[];
    for (final (at, wish) in widget.wishes.indexed) {
      final product = wish.productFullInfo;
      if (product == null) continue;
      final photo = _photos.putIfAbsent(product.id, GlobalKey.new);
      final place = widget.first + at;
      Widget comingFrom(Widget child) => _FromItsOldPlace(
          key: ValueKey(product.id),
          place: place,
          before: widget.before[product.id] ?? place,
          child: child);

      standing.add(comingFrom(_Standing(product: product, photo: photo)));
      told.add(comingFrom(_Told(product: product, photo: photo)));
    }

    return LavkooShelf(standing: standing, told: told);
  }
}

/// Lets a product go to its place from the one it had, once, when others before it are gone.
class _FromItsOldPlace extends StatefulWidget {
  const _FromItsOldPlace(
      {super.key,
      required this.place,
      required this.before,
      required this.child});

  final int place;
  final int before;
  final Widget child;

  @override
  State<_FromItsOldPlace> createState() => _FromItsOldPlaceState();
}

class _FromItsOldPlaceState extends State<_FromItsOldPlace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _way = AnimationController(vsync: this);
  late final Animation<double> _left =
      ReverseAnimation(_way.drive(CurveTween(curve: LavkooSpring.soft)));

  static const int _wide = WishListShelf.places;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_way.isAnimating || _way.isCompleted) return;
    final motion = LavkooMotion.of(context);
    if (widget.place == widget.before ||
        !motion.moves(MotionFeature.wishlist)) {
      _way.value = 1;
      return;
    }
    _way
      ..duration = motion.time(MotionFeature.wishlist, 1.4)
      ..forward();
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final towards = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final columns = (widget.before % _wide - widget.place % _wide) * towards;
    final shelves = widget.before ~/ _wide - widget.place ~/ _wide;

    return AnimatedBuilder(
      animation: _way,
      builder: (context, child) => _way.isCompleted
          ? child!
          : FractionalTranslation(
              translation: Offset(columns * _left.value, shelves * _left.value),
              child: child),
      child: widget.child,
    );
  }
}

/// A product in its niche, with the heart that takes it off the shelf.
class _Standing extends StatelessWidget {
  const _Standing({required this.product, required this.photo});

  final Product product;
  final GlobalKey photo;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isGone = ProductWidget.isSoldOut(product);
    final tag = 'kept-${product.id}';

    return Stack(children: [
      LavkooPress(
        onTap: () => RouterHelper.getProductDetailsRoute(
            action: RouteAction.push,
            productId: product.id,
            slug: product.slug,
            heroTag: tag,
            image: product.thumbnailFullUrl?.path,
            isFromWishList: true),
        outline: const NicheOutline(),
        label: product.name,
        child: AspectRatio(
          aspectRatio: _nicheShape,
          child: LavkooWindow(
            outline: const NicheOutline(),
            child: Opacity(
              opacity: isGone ? .5 : 1,
              child: SharedPhoto(
                tag: tag,
                child: CustomImageWidget(
                    key: photo, image: product.thumbnailFullUrl?.path ?? ''),
              ),
            ),
          ),
        ),
      ),
      if (isGone)
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 16,
          child: Center(
            child: LavkooTag(getTranslated('out_of_stock', context) ?? '',
                color: look.palette.surface, ink: look.palette.text),
          ),
        ),
      PositionedDirectional(
        end: 0,
        top: 0,
        child: Semantics(
          button: true,
          label: getTranslated('remove_from_wish', context),
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => _ask(context),
            child: LavkooHeart(look: look, isAdded: true, isNew: false),
          ),
        ),
      ),
    ]);
  }

  void _ask(BuildContext context) => showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => RemoveFromWishlistBottomSheet(
          productId: product.id,
          name: product.name,
          photo: product.thumbnailFullUrl?.path));
}

/// Who makes it, what it is, what others gave it, its price and the way to the basket.
class _Told extends StatelessWidget {
  const _Told({required this.product, required this.photo});

  final Product product;
  final GlobalKey photo;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final maker = _makerOf(context);
    final saving = ProductWidget.savingOf(product);
    final rating = product.averageRating ?? 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (maker.isNotEmpty)
        Text(maker,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: directionOf(maker),
            style: textMedium.copyWith(
                fontSize: 13, height: 1.5, color: look.garden.sandText)),
      LavkooName(withoutMaker(product.name ?? '', maker),
          style: textBold.copyWith(
              fontSize: 14.5, height: 1.4, color: look.palette.text)),
      if (rating > 0)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: ShopFact(
              icon: Icons.star_rounded,
              isStar: true,
              label: [
                rating.toStringAsFixed(1),
                if ((product.reviewCount ?? 0) > 0)
                  countedWords(context, product.reviewCount!, 'ratings'),
              ].join(' · ')),
        ),
      const Spacer(),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: LavkooPrice(
            ProductWidget.sellingPrice(context, product),
            size: 21,
            color: look.palette.text,
            former: saving == null
                ? null
                : PriceConverter.convertPrice(context, product.unitPrice),
            saving: saving,
          ),
        ),
        if (!ProductWidget.isSoldOut(product))
          OrderRoundButton(product: product, photo: photo),
      ]),
    ]);
  }

  /// The maker the product came with, or the one the shop's list of makers holds under its number.
  String _makerOf(BuildContext context) =>
      product.brand?.name ??
      context.watch<BrandController>().makerOf(product.brandId)?.name ??
      '';
}

/// The shelves while the shop is asked what stands on them.
class ShelvesOnTheirWay extends StatelessWidget {
  const ShelvesOnTheirWay({super.key});

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var shelf = 0; shelf < 3; shelf++)
            Padding(
              padding: const EdgeInsets.only(bottom: 26),
              child: LavkooShelf(standing: [
                for (var place = 0; place < WishListShelf.places; place++)
                  const AspectRatio(
                      aspectRatio: _nicheShape,
                      child: LavkooBone(outline: NicheOutline())),
              ], told: [
                for (var place = 0; place < WishListShelf.places; place++)
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LavkooBone.line(12, share: .4),
                        const SizedBox(height: 8),
                        LavkooBone.line(14, share: .8),
                        const SizedBox(height: 14),
                        LavkooBone.line(20, share: .5),
                      ]),
              ]),
            ),
        ]),
      );
}
