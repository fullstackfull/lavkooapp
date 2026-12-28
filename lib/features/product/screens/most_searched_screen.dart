import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/product/widgets/picture_wall.dart';
import 'package:syriapharmacy/features/product/widgets/under_the_lens.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// What is looked for most in the shop: the first of it lies under a reading glass, the others in round glasses below.
class MostSearchedScreen extends StatefulWidget {
  const MostSearchedScreen({super.key});

  @override
  State<MostSearchedScreen> createState() => _MostSearchedScreenState();
}

class _MostSearchedScreenState extends State<MostSearchedScreen> {
  final ScrollController _page = ScrollController();

  static const String _place = 'most-searched';

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.mostSearchingProduct;
    final products = found?.products;

    return LavkooPage(
      title: getTranslated('your_most_searching', context) ?? '',
      controller: _page,
      onRefresh: () => controller.getMostSearchingProduct(1),
      slivers: [
        if (products == null)
          const SliverToBoxAdapter(child: LavkooIfReached(child: _Bones()))
        else if (products.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: UnderTheLens(
                key: ValueKey(products.first.id),
                product: products.first,
                place: _place),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 34)),
          LavkooPager(
            controller: _page,
            onPaginate: controller.getMostSearchingProduct,
            totalSize: found?.totalSize,
            offset: found?.offset,
            sliver: PictureWall(
                products: products.sublist(1), place: _place, isRound: true),
          ),
        ],
      ],
    );
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: Column(children: [
            const LavkooBone(
                width: 230, height: 280, outline: NicheOutline(foot: 20)),
            const SizedBox(height: 40),
            Row(children: [
              for (var place = 0; place < 2; place++) ...[
                if (place > 0) const SizedBox(width: 20),
                Expanded(
                  child: AspectRatio(
                      aspectRatio: 1,
                      child: LavkooBone(outline: RoundOutline.all(200))),
                ),
              ],
            ]),
          ]),
        ),
      );
}
