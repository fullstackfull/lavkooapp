import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/hung_out_sign.dart';
import 'package:syriapharmacy/features/shop/widgets/other_shop.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The other shops of the market: a lane one walks down between two rows of houses, with a sign hung out from each of them.
class OtherShopsScreen extends StatelessWidget {
  const OtherShopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ShopController>();

    return LavkooPage(
      title: getTranslated('other_store', context) ?? '',
      onRefresh: controller.getMoreStore,
      slivers: [
        SliverToBoxAdapter(
          child: CustomPaint(
            painter: _HousesPainter(
                wall: LavkooLook.of(context).garden.strongFill,
                joint: LavkooLook.of(context).garden.strongLine),
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 40),
              child: Column(children: [
                for (final (at, shop) in controller.moreStoreList.indexed)
                  HungOutSign(
                    name: shop.name ?? '',
                    mark: shop.imageFullUrl?.path ?? '',
                    shut: shutWordsOf(context, shop),
                    isFromTheStart: at.isEven,
                    onTap: () => visitShop(shop),
                  ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

/// What is seen of the houses on both sides of the lane: a narrow strip of their walls, laid of stones.
class _HousesPainter extends CustomPainter {
  const _HousesPainter({required this.wall, required this.joint});

  final Color wall;
  final Color joint;

  static const double _deep = 9;
  static const double _stone = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = joint;
    for (final left in [0.0, size.width - _deep]) {
      canvas.drawRect(
          Rect.fromLTWH(left, 0, _deep, size.height), Paint()..color = wall);
      for (var y = _stone; y < size.height; y += _stone) {
        canvas.drawLine(Offset(left, y), Offset(left + _deep, y), line);
      }
    }
  }

  @override
  bool shouldRepaint(_HousesPainter old) =>
      old.wall != wall || old.joint != joint;
}
