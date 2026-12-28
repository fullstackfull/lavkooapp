import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';

/// A few things of which one stands in the light at a time, large, and its neighbours in the shade beside it. A finger brings the next one
/// into the light, and under them all of them stand small, to go to one at once.
class OneInTheLight extends StatefulWidget {
  const OneInTheLight({super.key, required this.products, required this.place});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  @override
  State<OneInTheLight> createState() => _OneInTheLightState();
}

class _OneInTheLightState extends State<OneInTheLight> {
  static const double _share = .74;
  static const double _widest = 400;

  PageController? _way;
  double _wide = 0;
  int _at = 0;

  /// A phone that is turned gives everything another width.
  PageController _wayFor(double width) {
    final share = math.min(_share, _widest / width);
    if (_way != null && _wide == width) return _way!;
    _way?.dispose();
    _wide = width;

    return _way = PageController(viewportFraction: share, initialPage: _at);
  }

  @override
  void dispose() {
    _way?.dispose();
    super.dispose();
  }

  void _goTo(int at) {
    final motion = LavkooMotion.of(context);
    if (motion.distance > 0) {
      _way!.animateToPage(at,
          duration: motion.duration * 1.6, curve: motion.curve);
    } else {
      _way!.jumpToPage(at);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = math.max(440.0, MediaQuery.sizeOf(context).height * .62);

    return Column(children: [
      SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, room) {
          final way = _wayFor(room.maxWidth);

          return PageView.builder(
            controller: way,
            clipBehavior: Clip.none,
            itemCount: widget.products.length,
            onPageChanged: (at) => setState(() => _at = at),
            itemBuilder: (context, at) => _InLight(
              key: ValueKey(widget.products[at].id),
              product: widget.products[at],
              place: widget.place,
              at: at,
              way: way,
            ),
          );
        }),
      ),
      if (widget.products.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: _AllOfThem(widget.products, at: _at, onGo: _goTo),
        ),
    ]);
  }
}

/// One thing in its niche, with the light falling out of it as far as it stands in the middle.
class _InLight extends StatefulWidget {
  const _InLight(
      {super.key,
      required this.product,
      required this.place,
      required this.at,
      required this.way});

  final Product product;
  final String place;
  final int at;
  final PageController way;

  @override
  State<_InLight> createState() => _InLightState();
}

class _InLightState extends State<_InLight> {
  final GlobalKey _photo = GlobalKey();

  static const double _shade = .5;
  static const double _smaller = .1;

  /// 1 in the middle of the page, and 0 a whole place beside it.
  double get _light {
    final way = widget.way;
    final middle = way.hasClients && way.position.hasContentDimensions
        ? way.page ?? way.initialPage.toDouble()
        : way.initialPage.toDouble();

    return (1 - (middle - widget.at).abs()).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final place = '${widget.place}-in-light';
    final words = WayToProduct(product,
        tag: WayToProduct.tagOf(product, place),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ProductWords(product, size: 18, isCentred: true),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(child: ProductPrice(product, size: 28, isCentred: true)),
            if (!ProductWidget.isSoldOut(product)) ...[
              const SizedBox(width: 14),
              OrderRoundButton(product: product, photo: _photo),
            ],
          ]),
        ]));
    final photo = ProductPhoto(product, photo: _photo, place: place);

    return AnimatedBuilder(
      animation: widget.way,
      builder: (context, _) {
        final light = _light;

        return Transform.scale(
          scale: 1 - _smaller * (1 - light),
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(children: [
              Expanded(
                child: Opacity(opacity: 1 - _shade * (1 - light), child: photo),
              ),
              LightOnTheFloor(height: 30, strength: light),
              const SizedBox(height: 6),
              IgnorePointer(
                ignoring: light < _shade,
                child: Opacity(opacity: light, child: words),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// All of them small in one row. The one in the light has a ring of light around it, and stays in sight.
class _AllOfThem extends StatefulWidget {
  const _AllOfThem(this.products, {required this.at, required this.onGo});

  final List<Product> products;
  final int at;
  final ValueChanged<int> onGo;

  @override
  State<_AllOfThem> createState() => _AllOfThemState();
}

class _AllOfThemState extends State<_AllOfThem> {
  final _scrolling = ScrollController();

  static const Size _niche = Size(54, 66);
  static const double _gap = 10;

  @override
  void didUpdateWidget(_AllOfThem old) {
    super.didUpdateWidget(old);
    if (old.at != widget.at) _keepInSight();
  }

  void _keepInSight() {
    if (!_scrolling.hasClients) return;
    final motion = LavkooMotion.of(context);
    final position = _scrolling.position;
    final to = (widget.at * (_niche.width + _gap) -
            (position.viewportDimension - _niche.width) / 2)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (motion.distance > 0) {
      _scrolling.animateTo(to, duration: motion.duration, curve: motion.curve);
    } else {
      _scrolling.jumpTo(to);
    }
  }

  @override
  void dispose() {
    _scrolling.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _niche.height,
        child: Center(
          child: ListView.separated(
            controller: _scrolling,
            shrinkWrap: true,
            clipBehavior: Clip.none,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: widget.products.length,
            separatorBuilder: (_, __) => const SizedBox(width: _gap),
            itemBuilder: (context, at) => LavkooPress(
              outline: const NicheOutline(),
              isSelected: at == widget.at,
              label: widget.products[at].name,
              onTap: () => widget.onGo(at),
              child: LavkooNiche(
                width: _niche.width,
                height: _niche.height,
                isChosen: at == widget.at,
                child: CustomImageWidget(
                    image: widget.products[at].thumbnailFullUrl?.path ?? '',
                    fit: BoxFit.cover,
                    drawnWidth: _niche.width),
              ),
            ),
          ),
        ),
      );
}
