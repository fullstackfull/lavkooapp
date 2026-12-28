import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shown_product.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// The offers a shop picked, each under a bell of glass on its foot of brass, in the lit window of the shop by night. How much is taken off
/// a thing is engraved on its foot.
class UnderGlass extends StatelessWidget {
  const UnderGlass(
      {super.key,
      required this.products,
      required this.place,
      required this.columns,
      this.hasButton = true});

  final List<Product> products;
  final String place;

  /// Null is one row that slides.
  final int? columns;
  final bool hasButton;

  static const double _air = 18;

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);
    final page = MediaQuery.of(context);
    final wide = page.size.width - edge * 2;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: LavkooStage(
        outline: edge == 0 ? RoundOutline.all(0) : null,
        light: const StageLight(floor: .52, spread: 1.1),
        padding: const EdgeInsets.only(top: 26, bottom: 20),
        child: SectionNight(
          // What stands in the window is measured by the window.
          child: MediaQuery(
            data: page.copyWith(size: Size(wide, page.size.height)),
            child: ShownProducts(
              count: products.length,
              columns: columns,
              width: 162,
              gap: 18,
              edge: _air,
              item: (context, at, width) => ShownProduct(
                products[at],
                key: ValueKey(products[at].id),
                place: place,
                photoHeight: ShownProduct.heightFor(context, width - 16),
                hasButton: hasButton,
                isCentred: true,
                stand: (context, photo) => _Bell(
                    saving: ProductWidget.savingOf(products[at]), child: photo),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A bell of glass on its foot, over [child].
class _Bell extends StatelessWidget {
  const _Bell({required this.saving, required this.child});

  final String? saving;
  final Widget child;

  static const double _knob = 15;
  static const double _glass = 8;
  static const double _foot = 30;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.night.garden;

    return CustomPaint(
      foregroundPainter: _BellPainter(garden.sandBright),
      child: Column(children: [
        Padding(
            padding:
                const EdgeInsets.fromLTRB(_glass, _knob + _glass, _glass, 0),
            child: child),
        Container(
          height: _foot,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(3), bottom: Radius.circular(12)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [garden.sandBright, garden.sand],
            ),
          ),
          child: saving == null
              ? _Grooves(garden.lampCardInk.withValues(alpha: .2))
              : Text(saving!,
                  textDirection: TextDirection.ltr,
                  textScaler: TextScaler.noScaling,
                  style: look
                      .figure(19, color: garden.lampCardInk)
                      .copyWith(fontWeight: FontWeight.w600, height: 1.2)),
        ),
      ]),
    );
  }
}

/// Turned into the brass of a foot that has nothing to say, so that it does not look like a plate somebody forgot to write on.
class _Grooves extends StatelessWidget {
  const _Grooves(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        ColoredBox(
            color: color,
            child: const SizedBox(width: double.infinity, height: 1.2)),
        const SizedBox(height: 4),
        ColoredBox(
            color: color,
            child: const SizedBox(width: double.infinity, height: 1.2)),
      ]);
}

class _BellPainter extends CustomPainter {
  const _BellPainter(this.brass);

  final Color brass;

  static const Color _glass = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final foot = size.height - _Bell._foot;
    final bell = const NicheOutline(foot: 0).pathOf(
        Rect.fromLTRB(0, _Bell._knob, size.width, foot), TextDirection.ltr);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _glass.withValues(alpha: .46);

    canvas
      ..drawPath(bell, Paint()..color = _glass.withValues(alpha: .05))
      ..drawPath(bell, line)
      // The light runs down the glass on one side.
      ..drawPath(
          Path()
            ..moveTo(size.width * .12, foot * .72)
            ..lineTo(size.width * .12, _Bell._knob + size.width * .46)
            ..quadraticBezierTo(size.width * .14, _Bell._knob + size.width * .2,
                size.width * .33, _Bell._knob + size.width * .11),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..color = _glass.withValues(alpha: .34))
      ..drawCircle(Offset(middle, 6), 5.5, Paint()..color = brass)
      ..drawRect(Rect.fromLTWH(middle - 2, 10, 4, _Bell._knob - 9),
          Paint()..color = brass);
  }

  @override
  bool shouldRepaint(_BellPainter old) => old.brass != brass;
}
