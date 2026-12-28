import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// What costs less now, hung from rails: the more is taken off a thing, the lower it hangs, and how much that is stands beside its cord.
class HangingOffers extends StatefulWidget {
  const HangingOffers({super.key, required this.products, required this.place});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  /// A rail with something on its way at every cord.
  static Widget bones() => const _Bones();

  @override
  State<HangingOffers> createState() => _HangingOffersState();
}

class _HangingOffersState extends State<HangingOffers> {
  /// Whatever hangs there when the page opens is let down before the eyes. What comes later hangs already.
  bool _isOpening = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _isOpening = false);
  }

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, room) {
          final columns = _Rail.columnsOf(room.crossAxisExtent);

          return SliverList.builder(
            itemCount: (widget.products.length / columns).ceil(),
            itemBuilder: (context, row) => _Rail(
              columns: columns,
              things: [
                for (final product
                    in widget.products.skip(row * columns).take(columns))
                  _Hanging(
                    key: ValueKey(product.id),
                    product: product,
                    place: widget.place,
                    isLetDown: _isOpening,
                  ),
              ],
            ),
          );
        },
      );
}

/// A brass rail from one edge of the page to the other, with what hangs from it.
class _Rail extends StatelessWidget {
  const _Rail({required this.columns, required this.things});

  final int columns;
  final List<Widget> things;

  static const double thick = 5;
  static const double _least = 210;
  static const double _gap = 16;

  /// Two beside each other on a phone, more where there is room for them.
  static int columnsOf(double width) =>
      math.max(2, (width - 2 * LavkooPage.gutter + _gap) ~/ (_least + _gap));

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 34),
      child: Stack(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) const SizedBox(width: _gap),
              Expanded(
                  child: column < things.length
                      ? things[column]
                      : const SizedBox.shrink()),
            ],
          ]),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: thick,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [look.night.garden.sandBright, look.garden.sand],
              ),
              boxShadow: [
                BoxShadow(
                    color: look.garden.shade,
                    offset: const Offset(0, 4),
                    blurRadius: 6),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class _Hanging extends StatefulWidget {
  const _Hanging(
      {super.key,
      required this.product,
      required this.place,
      required this.isLetDown});

  final Product product;
  final String place;

  /// Whether it hangs right under the rail at first and goes down to its place then.
  final bool isLetDown;

  @override
  State<_Hanging> createState() => _HangingState();
}

class _HangingState extends State<_Hanging> {
  final GlobalKey _photo = GlobalKey();
  late bool _isDown = !widget.isLetDown;

  /// How long the cord of a thing is without anything taken off it, and how much longer every hundredth makes it.
  static const double _short = 46;
  static const double _perHundredth = 1.3;
  static const int _most = 70;

  @override
  void initState() {
    super.initState();
    if (_isDown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isDown = true);
    });
  }

  static double cordOf(Product product) =>
      _short +
      math.min(ProductWidget.shareOff(product) ?? 0, _most) * _perHundredth;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final cord = cordOf(widget.product);
    final thing = _thing(look);

    return LavkooFollow(
      to: _isDown ? cord : _short,
      time: motion.moves(MotionFeature.reveal)
          ? motion.duration * 2.2
          : Duration.zero,
      builder: (context, hangs, _) => CustomPaint(
        painter: _CordPainter(look.garden.sand, hangs),
        child: Padding(
          padding: EdgeInsets.only(top: cord),
          child: Transform.translate(
              offset: Offset(0, hangs - cord), child: thing),
        ),
      ),
    );
  }

  Widget _thing(LavkooLook look) {
    final product = widget.product;
    final saving = ProductWidget.savingOf(product);

    return Stack(clipBehavior: Clip.none, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: .92,
          child: ProductPhoto(product,
              photo: _photo,
              place: '${widget.place}-hung',
              outline: RoundOutline.all(20)),
        ),
        const SizedBox(height: 10),
        ProductWords(product),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: ProductPrice(product, size: 19, hasSaving: false)),
          if (!ProductWidget.isSoldOut(product))
            OrderRoundButton(product: product, photo: _photo),
        ]),
      ]),
      if (saving != null)
        Positioned.fill(
          top: -_figure - 8,
          bottom: null,
          child: _BesideTheCord(
            child: Text(saving,
                maxLines: 1,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.noScaling,
                style: look
                    .figure(_figure, color: look.garden.sandText)
                    .copyWith(height: 1.1)),
          ),
        ),
    ]);
  }

  static const double _figure = 27;
}

/// Something small in the first half of a line, close to its middle.
class _BesideTheCord extends StatelessWidget {
  const _BesideTheCord({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
        const SizedBox(width: 12),
        const Spacer(),
      ]);
}

/// A cord from a ring on the rail down to what it holds.
class _CordPainter extends CustomPainter {
  const _CordPainter(this.color, this.length);

  final Color color;
  final double length;

  static const double _ring = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final ring = Offset(size.width / 2, _Rail.thick + 1);

    canvas
      ..drawCircle(ring, _ring, line)
      ..drawLine(ring.translate(0, _ring), Offset(ring.dx, length), line)
      ..drawCircle(Offset(ring.dx, length), 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CordPainter old) =>
      old.color != color || old.length != length;
}

class _Bones extends StatelessWidget {
  const _Bones();

  static const List<double> _cords = [96, 62];

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (final cords in [_cords, _cords.reversed])
            _Rail(columns: 2, things: [
              for (final cord in cords)
                Padding(
                  padding: EdgeInsets.only(top: cord),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: .92,
                        child: LavkooBone(
                            outline: RoundOutline(
                                BorderRadius.all(Radius.circular(20)))),
                      ),
                      SizedBox(height: 14),
                      LavkooBone(width: 110, height: 13),
                      SizedBox(height: 10),
                      LavkooBone(width: 74, height: 18),
                    ],
                  ),
                ),
            ]),
        ]),
      );
}
