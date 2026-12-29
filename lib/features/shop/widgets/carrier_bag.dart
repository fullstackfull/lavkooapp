import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The bag a customer carried home from a shop: in the colour of the shop's own awning, with the shop's label on its front, and something
/// that was bought there looking out of it.
class CarrierBag extends StatelessWidget {
  const CarrierBag(
      {super.key, required this.shop, required this.mark, required this.photo});

  final String shop;

  /// The addresses of the shop's mark and of the photograph of what was bought.
  final String mark;
  final String photo;

  static const double _shape = .72;
  static const double _photoTall = .56;
  static const double _bagTall = .66;
  static const double _handleTall = .2;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return AspectRatio(
      aspectRatio: _shape,
      child: LayoutBuilder(
        builder: (context, place) {
          final height = place.maxHeight;

          return Stack(alignment: Alignment.topCenter, children: [
            SizedBox(
              width: place.maxWidth * .66,
              height: height * _photoTall,
              child: LavkooWindow(
                  outline: const NicheOutline(foot: 4),
                  child: CustomImageWidget(image: photo)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: height * (_bagTall + _handleTall),
              child: CustomPaint(
                painter: _BagPainter(ShopAwning.clothOf(look, shop).$1,
                    cord: look.garden.sandBright,
                    mouth: _handleTall / (_bagTall + _handleTall)),
              ),
            ),
            Positioned(
              left: place.maxWidth * .13,
              right: place.maxWidth * .13,
              bottom: height * .07,
              child: _Label(shop: shop, mark: mark),
            ),
          ]);
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.shop, required this.mark});

  final String shop;
  final String mark;

  @override
  Widget build(BuildContext context) {
    final light = LavkooLook.of(context).experience.light;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: light.surface, borderRadius: BorderRadius.circular(6)),
      child: Column(children: [
        SizedBox.square(
          dimension: 34,
          child:
              ClipOval(child: LavkooMarkPlate.filled(name: shop, mark: mark)),
        ),
        const SizedBox(height: 4),
        // It is printed on the bag, and the bag does not grow with the reader's letters.
        MediaQuery.withNoTextScaling(
          child: LavkooName(shop,
              maxLines: 3,
              isCentred: true,
              style: tajawalHeavy.copyWith(
                  fontSize: 13.5, height: 1.25, color: light.text)),
        ),
      ]),
    );
  }
}

/// A paper bag that is a little wider at its foot, with the fold of its side in the shade and a handle of cord over its mouth.
class _BagPainter extends CustomPainter {
  const _BagPainter(this.paper, {required this.cord, required this.mouth});

  final Color paper;
  final Color cord;

  /// Where the bag opens, as a part of the height; the handle stands above it.
  final double mouth;

  static const double _narrower = .05;
  static const double _side = .13;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final top = size.height * mouth;
    final front = Path()
      ..moveTo(width * _narrower, top)
      ..lineTo(width * (1 - _narrower), top)
      ..lineTo(width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final side = Path()
      ..moveTo(width * (1 - _narrower), top)
      ..lineTo(width, size.height)
      ..lineTo(width * (1 - _side), size.height)
      ..lineTo(width * (1 - _side - _narrower * .2), top + size.height * .1)
      ..close();
    final box = Rect.fromLTRB(0, top, width, size.height);

    canvas
      ..drawPath(front, Paint()..color = paper)
      ..drawPath(
          front,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33FFFFFF), Color(0x00FFFFFF), Color(0x33000000)],
              stops: [0, .35, 1],
            ).createShader(box))
      ..drawPath(side, Paint()..color = const Color(0x29000000))
      ..drawLine(Offset(width * _narrower, top),
          Offset(width * (1 - _narrower), top), _line(1.4))
      ..drawPath(
          Path()
            ..moveTo(width * .32, top + 9)
            ..cubicTo(width * .32, -top * .3, width * .68, -top * .3,
                width * .68, top + 9),
          _line(3));
    for (final eye in const [.32, .68]) {
      canvas.drawCircle(
          Offset(width * eye, top + 9), 3.4, Paint()..color = cord);
    }
  }

  Paint _line(double thick) => Paint()
    ..color = cord
    ..style = PaintingStyle.stroke
    ..strokeWidth = thick;

  @override
  bool shouldRepaint(_BagPainter old) => old.paper != paper || old.cord != cord;
}
