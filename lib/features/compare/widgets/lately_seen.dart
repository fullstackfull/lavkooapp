import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/recently_viewed.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// What was looked at last on this phone, each in its niche and one tap away from being taken. Nothing where nothing was looked at yet.
class LatelySeen extends StatefulWidget {
  const LatelySeen({super.key, required this.without, required this.onTake});

  /// The numbers of the products that are taken already.
  final List<int> without;
  final ValueChanged<SuggestedProduct> onTake;

  @override
  State<LatelySeen> createState() => _LatelySeenState();
}

class _LatelySeenState extends State<LatelySeen> {
  static const int _most = 8;

  late final Future<List<Product>> _seen = _ask();

  Future<List<Product>> _ask() async {
    final search = context.read<SearchProductController>();
    final ids = (await RecentlyViewed.ids())
        .where((id) => !widget.without.contains(id))
        .take(_most)
        .toList();
    final products = await search.productsBehind(ids);

    return [
      for (final id in ids)
        if (products[id] case final product?) product
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _seen,
        builder: (context, answer) {
          final products = answer.data ?? const <Product>[];
          if (products.isEmpty) return const SizedBox.shrink();

          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LavkooHeading(getTranslated('recentlyViewed', context)!,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8)),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final product in products)
                          _Seen(product, onTake: widget.onTake)
                      ]),
                ),
              ]);
        },
      );
}

class _Seen extends StatelessWidget {
  const _Seen(this.product, {required this.onTake});

  final Product product;
  final ValueChanged<SuggestedProduct> onTake;

  static const double _width = 116;

  @override
  Widget build(BuildContext context) => LavkooPress(
        outline: RoundOutline.all(20),
        onTap: () => onTake(SuggestedProduct(
            id: product.id!, name: product.name ?? '', slug: product.slug)),
        child: Container(
          width: _width,
          padding: const EdgeInsets.all(6),
          child: Column(children: [
            SizedBox(
              width: _width,
              height: 122,
              child: LavkooWindow(
                outline: const NicheOutline(foot: 14),
                child: CustomImageWidget(
                    image: product.thumbnailFullUrl?.path ?? '',
                    drawnWidth: _width),
              ),
            ),
            const SizedBox(height: 8),
            ProductWords(product, size: 14, hasRating: false, isCentred: true),
            const SizedBox(height: 2),
            LavkooMoney(ProductWidget.sellingPrice(context, product), size: 17),
          ]),
        ),
      );
}
