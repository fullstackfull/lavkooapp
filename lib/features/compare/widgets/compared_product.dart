import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/compare/domain/models/compare_model.dart';
import 'package:syriapharmacy/features/compare/widgets/find_to_compare.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How a niche of the comparison stands: as wide as its column, and somewhat higher.
class _Niche extends StatelessWidget {
  const _Niche({required this.child});

  final Widget child;

  static const double _shape = .84;
  static const PaneOutline outline = NicheOutline(foot: 14);

  @override
  Widget build(BuildContext context) =>
      AspectRatio(aspectRatio: _shape, child: child);
}

/// A product of the comparison in its niche: a touch leads to its page, and in the free corner of the arch it is taken away.
class CompareCard extends StatelessWidget {
  const CompareCard({super.key, required this.product, this.onTakeAway});

  final Product? product;
  final VoidCallback? onTakeAway;

  static String tagOf(Product product) =>
      WayToProduct.tagOf(product, 'compared');

  static const double _button = 34;

  /// How far the button stands out over the corner of the niche.
  static const double _out = 13;

  @override
  Widget build(BuildContext context) {
    final product = this.product!;
    final tag = tagOf(product);

    return Stack(clipBehavior: Clip.none, children: [
      LavkooPress(
        outline: _Niche.outline,
        label: product.name,
        onTap: () => WayToProduct.go(product, tag: tag),
        child: _Niche(
          child: LavkooWindow(
            outline: _Niche.outline,
            child: SharedPhoto(
              tag: tag,
              child: CustomImageWidget(
                  image: '${product.thumbnailFullUrl?.path}',
                  fit: BoxFit.cover),
            ),
          ),
        ),
      ),
      PositionedDirectional(
        top: -_out,
        end: -_out,
        child: LavkooRoundGlass(
            size: _button,
            icon: Icons.close_rounded,
            label: getTranslated('remove', context)!,
            onTap: onTakeAway),
      ),
    ]);
  }
}

/// Where a product stood until it was taken away. It is still seen as a shade of itself, and a touch puts it back.
class PlaceOfOneGone extends StatelessWidget {
  const PlaceOfOneGone(this.product,
      {super.key, required this.isComingBack, required this.onPutBack});

  final Product product;
  final bool isComingBack;
  final VoidCallback onPutBack;

  static const double _shade = .22;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final undo = getTranslated('undo', context)!;

    return LavkooPress(
      outline: _Niche.outline,
      label: '$undo, ${product.name ?? ''}',
      onTap: isComingBack ? null : onPutBack,
      child: _Niche(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 1, end: isComingBack ? 1 : _shade),
          duration: LavkooMotion.of(context).time(MotionFeature.wishlist),
          builder: (context, seen, _) => Stack(fit: StackFit.expand, children: [
            DecoratedBox(
              decoration: PaneDecoration.of(look,
                  kind: PaneKind.inset, outline: _Niche.outline),
            ),
            Opacity(
              opacity: seen,
              child: LavkooWindow(
                outline: _Niche.outline,
                child: CustomImageWidget(
                    image: product.thumbnailFullUrl?.path ?? ''),
              ),
            ),
            Center(
              child: LavkooRoundPlate(
                child: isComingBack
                    ? const LavkooRings(width: 28)
                    : const Icon(Icons.undo_rounded, size: 22),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// On the front of the counter, under a product: another one is chosen in its place. Under a place that is free again, one is added.
class ChooseAnother extends StatelessWidget {
  const ChooseAnother({super.key, this.insteadOf});

  final CompareLists? insteadOf;

  @override
  Widget build(BuildContext context) {
    final ink = LavkooLook.of(context).garden.sandText;

    return LavkooPress(
      outline: RoundOutline.all(16),
      label: getTranslated(
          insteadOf == null ? 'compare_add' : 'choose_another', context),
      onTap: () => findToCompare(context, insteadOf: insteadOf),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 44,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(children: [
              Icon(
                  insteadOf == null
                      ? Icons.add_rounded
                      : Icons.swap_horiz_rounded,
                  size: 18,
                  color: ink),
              const SizedBox(width: 6),
              Text(
                  getTranslated(
                      insteadOf == null ? 'add_here' : 'change', context)!,
                  style: textBold.copyWith(fontSize: 14, color: ink)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A niche that nothing stands in yet.
class EmptyPlace extends StatelessWidget {
  const EmptyPlace({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      outline: _Niche.outline,
      onTap: () => findToCompare(context),
      child: _Niche(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: look.garden.fill,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(200), bottom: Radius.circular(14)),
              side: BorderSide(color: look.garden.strongLine),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            child: LayoutBuilder(
              builder: (context, room) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: room.maxWidth,
                  child: Column(children: [
                    LavkooRoundPlate(
                      isLit: true,
                      child: Icon(Icons.add_rounded,
                          size: 22, color: look.garden.lampInk),
                    ),
                    const SizedBox(height: 10),
                    Text(getTranslated('compare_add', context)!,
                        textAlign: TextAlign.center,
                        style: textMedium.copyWith(
                            fontSize: 13,
                            height: 1.35,
                            color: look.palette.text)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A product of the comparison that is on its way.
class ComparedBones extends StatelessWidget {
  const ComparedBones({super.key});

  @override
  Widget build(BuildContext context) => const _Niche(
      child: LavkooBones(child: LavkooBone(outline: _Niche.outline)));
}
