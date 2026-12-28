import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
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

  /// Its first pictures, while the products are on their way.
  static Widget bones() => const _Bones();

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
    final place = '${widget.place}-wall';
    final photo = ProductPhoto(product,
        photo: _photo, place: place, outline: widget.frame.outline);

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: WayToProduct(product,
          tag: WayToProduct.tagOf(product, place),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            ProductPrice(product, size: 19, isCentred: isRound, photo: _photo),
          ])),
    );
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  static const List<_Frame> _first = [_Frame.tall, _Frame.low];

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _column(_first)),
            const SizedBox(width: PictureWall._gap),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: PictureWall._lower),
                child: _column(_first.reversed),
              ),
            ),
          ]),
        ),
      );

  Widget _column(Iterable<_Frame> frames) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final frame in frames) ...[
          AspectRatio(
            aspectRatio: frame.shape,
            child: LavkooBone(outline: frame.outline),
          ),
          const SizedBox(height: 14),
          LavkooBone.line(13, share: .8),
          const SizedBox(height: 10),
          LavkooBone.line(18, share: .5),
          const SizedBox(height: 28),
        ],
      ]);
}
