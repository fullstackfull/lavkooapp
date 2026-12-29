import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A product somebody looks at closely: its photograph in a niche, and a reading glass over it in which the product stands nearer. The
/// glass is brought in once, from beside the photograph.
class UnderTheLens extends StatefulWidget {
  const UnderTheLens({super.key, required this.product, required this.place});

  final Product product;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  @override
  State<UnderTheLens> createState() => _UnderTheLensState();
}

class _UnderTheLensState extends State<UnderTheLens> {
  final GlobalKey _photo = GlobalKey();

  static const double _shape = 1.18;

  /// Where the photograph stands and where the glass comes to rest over it, as parts of the place.
  static const Rect _niche = Rect.fromLTWH(.2, .02, .6, .94);
  static const Offset _from = Offset(1.02, .92);
  static const Offset _rest = Offset(.62, .62);
  static const double _glass = .44;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final moves = motion.moves(MotionFeature.productImage);
    final product = widget.product;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: WayToProduct(product,
          tag: WayToProduct.tagOf(product, widget.place),
          child: Column(children: [
            AspectRatio(
              aspectRatio: _shape,
              child: LayoutBuilder(builder: (context, place) {
                final size = place.biggest;
                final niche = Rect.fromLTWH(
                    _niche.left * size.width,
                    _niche.top * size.height,
                    _niche.width * size.width,
                    _niche.height * size.height);

                return Stack(clipBehavior: Clip.none, children: [
                  Positioned.fromRect(
                    rect: niche,
                    child: ProductPhoto(product,
                        photo: _photo,
                        place: widget.place,
                        outline: const NicheOutline(foot: 20)),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: moves ? 0 : 1, end: 1),
                    duration: moves
                        ? motion.time(MotionFeature.productImage, 2)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    builder: (context, at, _) {
                      final over = Offset.lerp(_from, _rest, at)!;

                      return _ReadingGlass(
                        centre:
                            Offset(over.dx * size.width, over.dy * size.height),
                        diameter: _glass * size.width,
                        under: niche,
                        picture: product.thumbnailFullUrl?.path ?? '',
                      );
                    },
                  ),
                ]);
              }),
            ),
            const SizedBox(height: 14),
            ProductWords(product, size: 18, isCentred: true),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: ProductPrice(product, size: 26, isCentred: true)),
              if (!ProductWidget.isSoldOut(product))
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: OrderRoundButton(product: product, photo: _photo),
                ),
            ]),
          ])),
    );
  }
}

/// A round glass in a rim of brass with a handle to the lower right. What lies [under] it is seen through it, nearer.
class _ReadingGlass extends StatelessWidget {
  const _ReadingGlass({
    required this.centre,
    required this.diameter,
    required this.under,
    required this.picture,
  });

  final Offset centre;
  final double diameter;
  final Rect under;
  final String picture;

  static const double _nearer = 1.7;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final glass = Rect.fromCircle(center: centre, radius: diameter / 2);
    final near = Rect.fromLTWH(
      centre.dx + (under.left - centre.dx) * _nearer,
      centre.dy + (under.top - centre.dy) * _nearer,
      under.width * _nearer,
      under.height * _nearer,
    ).shift(-glass.topLeft);

    return Positioned.fromRect(
      rect: glass,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: CustomPaint(
            foregroundPainter: _RimPainter(
                bright: look.garden.sandBright,
                deep: look.garden.sand,
                shade: look.garden.shade),
            child: ClipOval(
              child: ColoredBox(
                color: look.palette.surface,
                child: Stack(children: [
                  Positioned.fromRect(
                      rect: near, child: CustomImageWidget(image: picture)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter(
      {required this.bright, required this.deep, required this.shade});

  final Color bright;
  final Color deep;
  final Color shade;

  static const double _rim = 7;
  static const double _towards = math.pi * .28;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2;
    final box = Rect.fromCircle(center: centre, radius: radius);
    final brass = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bright, deep, bright, deep],
        stops: const [0, .4, .7, 1],
      ).createShader(box.inflate(radius));

    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(_towards);
    _handle(canvas, radius, brass);
    canvas
      ..restore()
      ..drawCircle(
          centre,
          radius + _rim / 2,
          brass
            ..style = PaintingStyle.stroke
            ..strokeWidth = _rim)
      ..drawCircle(
          centre,
          radius - .5,
          Paint()
            ..color = shade
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1)
      ..drawArc(
          box.deflate(radius * .16),
          math.pi * 1.08,
          math.pi * .34,
          false,
          Paint()
            ..color = const Color(0x8CFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 5);
  }

  void _handle(Canvas canvas, double radius, Paint brass) {
    final neck = Rect.fromLTWH(radius + _rim - 1, -5, radius * .16, 10);
    final grip = Rect.fromLTWH(neck.right - 1, -9, radius * .72, 18);

    canvas
      ..drawRect(neck, brass)
      ..drawRRect(
          RRect.fromRectAndRadius(grip, const Radius.circular(9)),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2E5A46), Color(0xFF12382A), Color(0xFF0A2319)],
            ).createShader(grip))
      ..drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(grip.right - 9, -9, 9, 18),
              const Radius.circular(5)),
          brass);
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.bright != bright || old.deep != deep || old.shade != shade;
}
