import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// Products as pictures on a wall: large ones and small ones in columns that do not begin at the same height, with the words under each
/// on the wall itself and not on a card.
class PictureWall extends StatelessWidget {
  const PictureWall({
    super.key,
    required this.products,
    required this.place,
    this.isRound = false,
  });

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  /// Whether they all hang in round frames of brass, with their words in the middle.
  final bool isRound;

  static const double _roomForThree = 640;
  static const double _gap = 14;

  /// How much lower every second column begins.
  static const double _lower = 56;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, room) {
          final columns = room.crossAxisExtent >= _roomForThree ? 3 : 2;

          return SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
            sliver: SliverCrossAxisGroup(slivers: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0)
                  const SliverConstrainedCrossAxis(
                    maxExtent: _gap,
                    sliver: SliverToBoxAdapter(child: SizedBox.shrink()),
                  ),
                SliverPadding(
                  padding: EdgeInsets.only(top: column.isOdd ? _lower : 0),
                  sliver: SliverList.builder(
                    itemCount: ((products.length - column) / columns).ceil(),
                    itemBuilder: (context, row) {
                      final at = row * columns + column;

                      return _Picture(
                          key: ValueKey(products[at].id),
                          product: products[at],
                          place: place,
                          frame: isRound
                              ? _Frame.round
                              : (row + column).isEven
                                  ? _Frame.tall
                                  : _Frame.low);
                    },
                  ),
                ),
              ],
            ]),
          );
        },
      );
}

enum _Frame {
  tall(.72, NicheOutline(foot: 20)),
  low(1.02, RoundOutline(BorderRadius.all(Radius.circular(20)))),
  round(1, RoundOutline(BorderRadius.all(Radius.circular(400))));

  const _Frame(this.shape, this.outline);

  final double shape;
  final PaneOutline outline;
}

class _Picture extends StatefulWidget {
  const _Picture(
      {super.key,
      required this.product,
      required this.place,
      required this.frame});

  final Product product;
  final String place;
  final _Frame frame;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  final GlobalKey _photo = GlobalKey();

  static const double _rim = 4;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final isRound = widget.frame == _Frame.round;
    final photo = ProductPhoto(product,
        photo: _photo,
        place: '${widget.place}-wall',
        outline: widget.frame.outline);

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: widget.frame.shape,
          child: isRound
              ? DecoratedBox(
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: LavkooLook.of(context).garden.sand,
                          width: _rim)),
                  child: Padding(
                      padding: const EdgeInsets.all(_rim), child: photo))
              : photo,
        ),
        const SizedBox(height: 10),
        SizedBox(
            width: double.infinity,
            child: ProductWords(product, isCentred: isRound)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: ProductPrice(product, size: 19, isCentred: isRound)),
          if (!ProductWidget.isSoldOut(product))
            OrderRoundButton(product: product, photo: _photo),
        ]),
      ]),
    );
  }
}
