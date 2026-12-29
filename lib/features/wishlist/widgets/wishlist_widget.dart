import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_heart.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/domain/models/wishlist_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

const double _nicheShape = .86;

/// One shelf of what a customer keeps: two products on a board, each in its niche, and under the
/// board what they are and what they cost today.
class WishListShelf extends StatefulWidget {
  const WishListShelf(
      {super.key,
      required this.wishes,
      required this.onPutBack,
      this.first = 0,
      this.before = const {},
      this.takenAway,
      this.isPuttingBack = false});

  /// How many stand side by side.
  static const int places = 2;

  final List<WishlistModel> wishes;

  /// The place of the first of them, counted over all shelves.
  final int first;

  /// Where each product stood before. One that stands elsewhere now goes there from its old place.
  final Map<int?, int> before;

  /// The product that was just taken from the shelf. Its niche is empty and offers it again.
  final int? takenAway;
  final bool isPuttingBack;
  final ValueChanged<int?> onPutBack;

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

      final isTaken = product.id == widget.takenAway;
      standing.add(comingFrom(_Place(
        isEmpty: isTaken,
        wayBack: _WayBack(
            name: product.name,
            isAsking: widget.isPuttingBack,
            onTap: () => widget.onPutBack(product.id)),
        child: _Standing(product: product, photo: photo),
      )));
      told.add(comingFrom(isTaken
          ? Align(
              alignment: AlignmentDirectional.topStart,
              child: ProductWords(product, hasRating: false))
          : _Told(product: product, photo: photo)));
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

/// A place on the shelf: what stands there, or, once that was taken away, the way back.
class _Place extends StatelessWidget {
  const _Place(
      {required this.isEmpty, required this.wayBack, required this.child});

  final bool isEmpty;
  final Widget wayBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        if (isEmpty) wayBack,
        IgnorePointer(
          ignoring: isEmpty,
          child: AnimatedOpacity(
            opacity: isEmpty ? 0 : 1,
            duration: LavkooMotion.of(context).time(MotionFeature.wishlist),
            child: child,
          ),
        ),
      ]);
}

class _WayBack extends StatelessWidget {
  const _WayBack(
      {required this.name, required this.isAsking, required this.onTap});

  final String? name;
  final bool isAsking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final undo = getTranslated('undo', context)!;

    return LavkooPress(
      onTap: isAsking ? null : onTap,
      outline: const NicheOutline(),
      label: '$undo, ${name ?? ''}',
      child: AspectRatio(
        aspectRatio: _nicheShape,
        child: DecoratedBox(
          decoration: PaneDecoration.of(look,
              kind: PaneKind.inset, outline: const NicheOutline()),
          child: Center(
            child: isAsking
                ? const LavkooRings(width: 34)
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.undo_rounded,
                        size: 26, color: look.palette.primary),
                    const SizedBox(height: 8),
                    Text(undo,
                        style: textBold.copyWith(
                            fontSize: 15, color: look.palette.primary)),
                  ]),
          ),
        ),
      ),
    );
  }
}

/// A product in its niche, with the heart that takes it off the shelf. Nothing is asked first: the empty niche is the way back.
class _Standing extends StatelessWidget {
  const _Standing({required this.product, required this.photo});

  final Product product;
  final GlobalKey photo;

  static const String _place = 'kept';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isGone = ProductWidget.isSoldOut(product);
    final tag = WayToProduct.tagOf(product, _place);
    final isLeaving = context.select<WishListController, bool>(
        (wishes) => wishes.isAsked(product.id));

    return Stack(children: [
      LavkooPress(
        onTap: () => WayToProduct.go(product, tag: tag, isFromWishList: true),
        outline: const NicheOutline(),
        label: product.name,
        child: AspectRatio(
          aspectRatio: _nicheShape,
          child: LavkooWindow(
            outline: const NicheOutline(),
            child: Opacity(
              opacity: isGone ? .5 : 1,
              child: SharedPhoto(
                key: photo,
                tag: tag,
                child: CustomImageWidget(
                    image: product.thumbnailFullUrl?.path ?? ''),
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
            onTap: isLeaving ? null : () => _takeAway(context),
            child: LavkooHeart(look: look, isAdded: !isLeaving),
          ),
        ),
      ),
    ]);
  }

  void _takeAway(BuildContext context) {
    LavkooTouch.light();
    context.read<WishListController>().removeWishList(product.id);
  }
}

/// Who makes it, what it is, what others gave it, its price and the way to the basket.
class _Told extends StatelessWidget {
  const _Told({required this.product, required this.photo});

  final Product product;
  final GlobalKey photo;

  @override
  Widget build(BuildContext context) => WayToProduct(product,
      tag: WayToProduct.tagOf(product, _Standing._place),
      isFromWishList: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProductWords(product),
        const Spacer(),
        const SizedBox(height: 6),
        ProductPrice(product, photo: photo),
      ]));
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
