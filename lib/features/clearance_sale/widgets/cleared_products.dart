import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// What is cleared, one thing after the other. Tied to each is a large paper tag with what it is, how much is taken off and what it costs
/// now, once at its one side and once at the other.
class ClearedProducts extends StatelessWidget {
  const ClearedProducts(
      {super.key, required this.products, required this.place});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  /// The same while they are on their way.
  static Widget bones() => const _Bones();

  /// The least room a thing with its tag needs before two of them stand beside each other.
  static const double _least = 340;
  static const double _gap = 18;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, room) {
          final columns = math.max(1, room.crossAxisExtent ~/ _least);
          final rows = (products.length / columns).ceil();

          return SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
            sliver: SliverList.separated(
              itemCount: rows,
              separatorBuilder: (_, __) => const SizedBox(height: _gap),
              itemBuilder: (context, row) => Row(children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: switch (row * columns + column) {
                      final at when at < products.length => _Cleared(
                          key: ValueKey(products[at].id),
                          product: products[at],
                          place: place,
                          isTagBehind: (row + column).isEven),
                      _ => const SizedBox.shrink(),
                    },
                  ),
                ],
              ]),
            ),
          );
        },
      );
}

class _Cleared extends StatefulWidget {
  const _Cleared(
      {super.key,
      required this.product,
      required this.place,
      required this.isTagBehind});

  final Product product;
  final String place;

  /// Whether the tag lies towards the end of the line, or towards its beginning.
  final bool isTagBehind;

  @override
  State<_Cleared> createState() => _ClearedState();
}

class _ClearedState extends State<_Cleared> {
  final GlobalKey _photo = GlobalKey();

  static const double _photoWide = 142;
  static const double _photoHigh = 178;

  /// How far a tag slips under its photograph.
  static const double _tuck = 10;

  @override
  Widget build(BuildContext context) {
    final isBehind = widget.isTagBehind;
    final photo = SizedBox(
      width: _photoWide,
      height: _photoHigh,
      child: ProductPhoto(widget.product,
          photo: _photo, place: '${widget.place}-tagged'),
    );

    return Stack(alignment: AlignmentDirectional.center, children: [
      Padding(
        padding: EdgeInsetsDirectional.only(
            start: isBehind ? _photoWide + _tuck : 0,
            end: isBehind ? 0 : _photoWide + _tuck),
        child:
            _PaperTag(widget.product, isTiedAtStart: isBehind, photo: _photo),
      ),
      PositionedDirectional(
        start: isBehind ? 0 : null,
        end: isBehind ? null : 0,
        top: 0,
        bottom: 0,
        child: Center(child: photo),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _CordPainter(
              LavkooLook.of(context).garden.sand,
              isFromLeft:
                  isBehind == (Directionality.of(context) == TextDirection.ltr),
              photo: _photoWide,
              hole: _photoWide + _tuck + _PaperTag.outline.holeAt,
            ),
          ),
        ),
      ),
      // Holds the row as high as the photograph where the tag has little to say.
      const SizedBox(height: _photoHigh + 8, width: double.infinity),
    ]);
  }
}

class _PaperTag extends StatelessWidget {
  const _PaperTag(this.product,
      {required this.isTiedAtStart, required this.photo});

  final Product product;
  final bool isTiedAtStart;
  final GlobalKey photo;

  static const TagOutline outline = TagOutline();
  static const double _atTheHole = 30;
  static const double _air = 14;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final saving = ProductWidget.savingOf(product);

    return LavkooPane(
      kind: PaneKind.solid,
      outline: isTiedAtStart
          ? outline
          : const TagOutline(tiedAt: AlignmentDirectional.centerEnd),
      padding: EdgeInsetsDirectional.fromSTEB(isTiedAtStart ? _atTheHole : _air,
          _air, isTiedAtStart ? _air : _atTheHole, _air),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (saving != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(saving,
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  style: look
                      .figure(38, color: look.garden.sandText)
                      .copyWith(height: 1.05)),
            ),
          ProductWords(product),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: ProductPrice(product, hasSaving: false)),
            if (!ProductWidget.isSoldOut(product))
              OrderRoundButton(product: product, photo: photo),
          ]),
        ],
      ),
    );
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  static const int _things = 4;

  @override
  Widget build(BuildContext context) {
    const things = [
      LavkooBone(
          width: _ClearedState._photoWide,
          height: _ClearedState._photoHigh,
          outline: NicheOutline()),
      SizedBox(width: _ClearedState._tuck),
      Expanded(child: LavkooBone(height: 136, outline: TagOutline())),
    ];

    return LavkooBones(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        child: Column(spacing: ClearedProducts._gap, children: [
          for (var at = 0; at < _things; at++)
            Row(
                textDirection: at.isEven
                    ? Directionality.of(context)
                    : Directionality.of(context) == TextDirection.ltr
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                children: things),
        ]),
      ),
    );
  }
}

/// The cord from the side of the photograph to the hole of the tag. It hangs through a little.
class _CordPainter extends CustomPainter {
  const _CordPainter(this.color,
      {required this.isFromLeft, required this.photo, required this.hole});

  final Color color;

  /// Whether the photograph is at the left.
  final bool isFromLeft;

  /// How far in the side of the photograph is, and how far the hole.
  final double photo;
  final double hole;

  static const double _knotAbove = 34;
  static const double _slack = 16;

  @override
  void paint(Canvas canvas, Size size) {
    double across(double from) => isFromLeft ? from : size.width - from;
    final middle = size.height / 2;
    final knot = Offset(across(photo - 2), middle - _knotAbove);
    final eye = Offset(across(hole), middle);
    final cord = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(
          Path()
            ..moveTo(knot.dx, knot.dy)
            ..quadraticBezierTo((knot.dx + eye.dx) / 2,
                middle - _knotAbove + _slack, eye.dx, eye.dy),
          cord)
      ..drawPath(
          Path()
            ..moveTo(knot.dx, knot.dy)
            ..quadraticBezierTo(knot.dx + (eye.dx - knot.dx) * .1,
                middle + _slack / 2, eye.dx, eye.dy),
          cord)
      ..drawCircle(knot, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CordPainter old) =>
      old.color != color ||
      old.isFromLeft != isFromLeft ||
      old.photo != photo ||
      old.hole != hole;
}
