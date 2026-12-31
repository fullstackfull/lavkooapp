import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// All the products of the small shop of [slug], or those [words] find in it, as many as the reader goes down to.
class SmallShopGoodsList extends StatefulWidget {
  const SmallShopGoodsList({
    super.key,
    required this.slug,
    required this.scrolling,
    this.words = '',
    this.onSeeAll,
  });

  final String slug;
  final String words;

  /// What scrolls the page it stands on.
  final ScrollController scrolling;

  /// Leaves the search.
  final VoidCallback? onSeeAll;

  @override
  State<SmallShopGoodsList> createState() => SmallShopGoodsListState();
}

class SmallShopGoodsListState extends State<SmallShopGoodsList> {
  List<Product> _products = const [];
  SmallShopGoods? _last;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    ask();
  }

  @override
  void didUpdateWidget(SmallShopGoodsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.words == widget.words && oldWidget.slug == widget.slug)
      return;
    _products = const [];
    _last = null;
    _hasFailed = false;
    ask();
  }

  /// Whether that part came.
  Future<bool> ask([int page = 1]) async {
    final words = widget.words;
    final answer =
        await sl<IdentityShop>().goods(widget.slug, page: page, words: words);
    if (!mounted || words != widget.words) return true;
    // A small shop that closed meanwhile has nothing in it.
    final came = answer.came ??
        (answer.isGone && page == 1
            ? const SmallShopGoods(products: [], total: 0, page: 1, lastPage: 1)
            : null);
    setState(() {
      _hasFailed = came == null;
      if (came == null) return;
      _last = came;
      _products = page == 1 ? came.products : [..._products, ...came.products];
    });
    return came != null;
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    final words = widget.words;

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LavkooHeading(
                words.isEmpty
                    ? getTranslated('all_products', context)!
                    : getTranslated('results_for', context)!
                        .replaceFirst('{words}', keptApart(words)),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4)),
            if (last != null && _products.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Semantics(
                  liveRegion: words.isNotEmpty,
                  child: Text(countOfItems(context, last.total),
                      style: textRegular.copyWith(
                          fontSize: 14,
                          height: 1.5,
                          color: LavkooLook.of(context).palette.mutedText)),
                ),
              ),
          ]),
        ),
      ),
      if (last == null)
        SliverToBoxAdapter(
            child: _hasFailed ? LavkooAskAgain(onAsk: ask) : const _Waiting())
      else if (_products.isEmpty)
        SliverToBoxAdapter(
          child: LavkooEmpty(
            scene: LavkooScene.searchNone,
            title: getTranslated(
                words.isEmpty
                    ? 'nothing_in_this_shop_yet'
                    : 'nothing_of_this_name_here',
                context)!,
            action: widget.onSeeAll == null
                ? null
                : LavkooButton(
                    look: LavkooLook.of(context),
                    label: getTranslated('all_products', context)!,
                    onTap: widget.onSeeAll,
                  ),
          ),
        )
      else
        LavkooPager(
          controller: widget.scrolling,
          onPaginate: ask,
          // Pages are counted, whatever the server holds a page to be.
          limit: 1,
          totalSize: last.lastPage,
          offset: last.page,
          sliver: LavkooProducts(products: _products),
        ),
    ]);
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            for (var at = 0; at < 2; at++) ...[
              if (at > 0) const SizedBox(width: 12),
              const Expanded(
                child: AspectRatio(aspectRatio: 3 / 4, child: LavkooBone()),
              ),
            ],
          ]),
        ),
      );
}
