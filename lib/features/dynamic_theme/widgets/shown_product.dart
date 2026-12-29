import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A product that a section shows in a shape of its own and not on the card of the shop. It does what the card does: the heart, the shades
/// and the way into the bag are all there.
///
/// It stands in a row in which all are as high as the highest, and its price on the last line of it.
class ShownProduct extends StatefulWidget {
  const ShownProduct(
    this.product, {
    super.key,
    required this.place,
    required this.photoHeight,
    this.outline = const NicheOutline(),
    this.stand,
    this.hasButton = true,
    this.hasSaving = false,
    this.isCentred = false,
    this.air = EdgeInsets.zero,
  });

  final Product product;

  /// Names the section, see [ProductPhoto.place].
  final String place;
  final double photoHeight;
  final PaneOutline outline;

  /// Puts around the photograph what the section holds its products with, and under it what comes before the words.
  final Widget Function(BuildContext context, Widget photo)? stand;

  /// Whether it can be put into the bag from here, which its merchant may turn off.
  final bool hasButton;

  /// Off where [stand] tells the saving in its own way.
  final bool hasSaving;
  final bool isCentred;

  /// Around the words.
  final EdgeInsets air;

  /// How high a photograph of this [width] is in the proportions the look has for the pictures of products.
  static double heightFor(BuildContext context, double width) =>
      width / LavkooLook.of(context).layout.imageAspect;

  @override
  State<ShownProduct> createState() => _ShownProductState();
}

class _ShownProductState extends State<ShownProduct> with OrdersFromACard {
  final GlobalKey _photo = GlobalKey();

  /// The code of the shade that was picked here.
  String? _shade;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final photo = SizedBox(
      height: widget.photoHeight,
      child: ProductPhoto(product,
          photo: _photo,
          place: widget.place,
          outline: widget.outline,
          picture: ProductShades.photoOf(product, _shade)),
    );

    return WayToProduct(product,
        tag: WayToProduct.tagOf(product, widget.place),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          widget.stand?.call(context, photo) ?? photo,
          Expanded(
            child: Padding(
              padding: widget.air,
              child: Column(
                  crossAxisAlignment: widget.isCentred
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    ProductWords(product, isCentred: widget.isCentred),
                    ProductShades(product,
                        picked: _shade,
                        onPick: (shade) => setState(() => _shade = shade),
                        onMore: () =>
                            order(product, photo: _photo, shade: _shade)),
                    const Spacer(),
                    const SizedBox(height: 6),
                    ProductPrice(product,
                        size: 19,
                        hasSaving: widget.hasSaving,
                        isCentred: widget.isCentred,
                        isLevel: true,
                        photo: widget.hasButton ? _photo : null,
                        shade: _shade),
                  ]),
            ),
          ),
        ]));
  }
}

/// Things beside each other in a row that slides under the finger, or in rows of a few under each other. All in a row are as high as the
/// highest of them, and what they stand on or hang from goes along behind them, from one edge to the other.
class LevelRow extends StatelessWidget {
  const LevelRow.sliding({
    super.key,
    required this.children,
    required double this.width,
    this.along,
    this.alongAt = 0,
    this.gap = 16,
    this.edge,
  })  : places = 0,
        between = 0;

  const LevelRow.inRows({
    super.key,
    required this.children,
    required this.places,
    this.along,
    this.alongAt = 0,
    this.gap = 16,
    this.between = 26,
    this.edge,
  }) : width = null;

  final List<Widget> children;

  /// Of each of them in a row that slides.
  final double? width;

  /// How many stand beside each other in a row that does not.
  final int places;
  final Widget? along;

  /// How far under the upper edge of the row [along] lies.
  final double alongAt;
  final double gap;

  /// Between two rows.
  final double between;

  /// Beside the first and the last, that of the section where nothing is said.
  final double? edge;

  /// How wide [columns] of them are in a page of [width].
  static double widthOf(BuildContext context, int columns,
          {double gap = 16, double? edge}) =>
      (MediaQuery.sizeOf(context).width -
          (edge ?? SectionEdge.of(context)) * 2 -
          gap * (columns - 1)) /
      columns;

  @override
  Widget build(BuildContext context) {
    final air =
        EdgeInsets.symmetric(horizontal: edge ?? SectionEdge.of(context));

    if (width case final width?) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(minWidth: MediaQuery.sizeOf(context).width),
          child: _held(
            air,
            Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (at, child) in children.indexed) ...[
                if (at > 0) SizedBox(width: gap),
                SectionPart(
                    index: at, child: SizedBox(width: width, child: child)),
              ],
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      for (var first = 0; first < children.length; first += places) ...[
        if (first > 0) SizedBox(height: between),
        _held(
          air,
          Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var at = first; at < first + places; at++) ...[
              if (at > first) SizedBox(width: gap),
              Expanded(
                child: switch (children.elementAtOrNull(at)) {
                  final child? => SectionPart(index: at, child: child),
                  null => const SizedBox.shrink(),
                },
              ),
            ],
          ]),
        ),
      ],
    ]);
  }

  Widget _held(EdgeInsets air, Widget row) => Stack(children: [
        if (along case final along?)
          Positioned(left: 0, right: 0, top: alongAt, child: along),
        Padding(padding: air, child: IntrinsicHeight(child: row)),
      ]);
}

/// Products in the shape their section gives them, sliding or in columns.
class ShownProducts extends StatelessWidget {
  const ShownProducts({
    super.key,
    required this.count,
    required this.item,
    required this.columns,
    required this.width,
    this.along,
    this.alongAt,
    this.gap = 16,
    this.edge,
  });

  final int count;

  /// One of them, [width] wide.
  final Widget Function(BuildContext context, int at, double width) item;

  /// Null where they stand in one row that slides.
  final int? columns;

  /// Of one in the row that slides.
  final double width;
  final Widget? along;

  /// Where [along] lies behind things of this width.
  final double Function(double width)? alongAt;
  final double gap;
  final double? edge;

  /// Letters that were made larger need some more room.
  static const double _mostRoom = 1.35;

  @override
  Widget build(BuildContext context) {
    final columns = this.columns;
    final letters =
        (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, _mostRoom);
    final each = columns == null
        ? width * letters
        : LevelRow.widthOf(context, columns, gap: gap, edge: edge);
    final things = [for (var at = 0; at < count; at++) item(context, at, each)];
    final at = alongAt?.call(each) ?? 0;

    return columns == null
        ? LevelRow.sliding(
            width: each,
            along: along,
            alongAt: at,
            gap: gap,
            edge: edge,
            children: things)
        : LevelRow.inRows(
            places: columns,
            along: along,
            alongAt: at,
            gap: gap,
            edge: edge,
            children: things);
  }
}
