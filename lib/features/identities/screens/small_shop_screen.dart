import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/features/identities/widgets/chosen_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_head.dart';
import 'package:syriapharmacy/features/identities/widgets/in_a_small_shop.dart';
import 'package:syriapharmacy/features/identities/widgets/share_an_address.dart';
import 'package:syriapharmacy/features/identities/widgets/small_shop_basket.dart';
import 'package:syriapharmacy/features/identities/widgets/small_shop_goods.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The page of a person or a shop as a small shop of its own, in its own colours: who they are, a search among their goods, their lists, and
/// the basket of the app at its foot. What is sold here is sold by the shop, at its prices.
class SmallShopScreen extends StatefulWidget {
  const SmallShopScreen({super.key, required this.slug, required this.name});

  final String slug;

  /// What the page is called until it has come.
  final String name;

  @override
  State<SmallShopScreen> createState() => _SmallShopScreenState();
}

class _SmallShopScreenState extends State<SmallShopScreen> {
  final _scrolling = ScrollController();
  final _written = TextEditingController();
  final _goods = GlobalKey<SmallShopGoodsListState>();

  IdentityPage? _page;
  bool _isGone = false;
  bool _hasFailed = false;
  String _words = '';

  /// Which of the names over the page is open; the first is all of it.
  int _open = 0;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void dispose() {
    _scrolling.dispose();
    _written.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final answer = await sl<IdentityShop>().page(widget.slug);
    if (!mounted) return;
    setState(() {
      _isGone = answer.isGone;
      _hasFailed = answer.came == null && !answer.isGone;
      // What was read already stays where the shop could not be asked again.
      if (answer.came != null || answer.isGone) _page = answer.came;
      if (_open >= _names(context).length) _open = 0;
    });
    if (_page?.smallShop != null) {
      SmallShops.enter(widget.slug, ModalRoute.of(context));
    }
  }

  Future<void> _askAgain() => Future.wait([
        _ask(),
        if (_goods.currentState case final goods?) goods.ask(),
      ]);

  void _lookFor(String words) {
    if (words.trim() == _words) return;
    if (_scrolling.hasClients) _scrolling.jumpTo(0);
    setState(() => _words = words.trim());
  }

  void _seeAll() {
    _written.clear();
    _lookFor('');
  }

  List<String> _names(BuildContext context) => [
        getTranslated('home', context)!,
        for (final list in _page?.lists ?? const <ChosenList>[])
          list.title.isEmpty ? getTranslated('products', context)! : list.title,
        if (_page?.identity.about != null)
          getTranslated('about_them', context)!,
      ];

  @override
  Widget build(BuildContext context) {
    final page = _page;
    final isOpen = page?.smallShop != null;

    return InASmallShop(
      slug: widget.slug,
      child: WearsASmallShop(
        slug: widget.slug,
        child: LavkooPage(
          title: page?.identity.name ?? widget.name,
          controller: _scrolling,
          onRefresh: _askAgain,
          isEmpty: _isGone || page != null && !isOpen,
          beginsWithItsName: isOpen && _words.isEmpty,
          actions: [
            if (page?.smallShop?.shareUrl case final address?)
              ShareAnAddress(address),
          ],
          bottom: isOpen ? const SmallShopBasket() : null,
          slivers: isOpen
              ? _shop(page!)
              : [SliverToBoxAdapter(child: _instead(page))],
        ),
      ),
    );
  }

  /// While there is no small shop to be seen: it is on its way, did not come, is closed or gone.
  Widget _instead(IdentityPage? page) => Builder(
        builder: (context) => page != null
            ? LavkooEmpty(
                scene: LavkooScene.searchNone,
                title: getTranslated('small_shop_is_closed', context)!,
                action: LavkooButton(
                  look: LavkooLook.of(context),
                  label: getTranslated('see_what_they_chose', context)!,
                  onTap: () => RouterHelper.getIdentityRoute(
                      action: RouteAction.pushReplacement,
                      slug: widget.slug,
                      name: page.identity.name),
                ),
              )
            : _isGone
                ? LavkooEmpty(
                    scene: LavkooScene.searchNone,
                    title: getTranslated('page_no_longer_here', context)!)
                : _hasFailed
                    ? LavkooAskAgain(onAsk: _ask)
                    : const IdentityWaiting(),
      );

  List<Widget> _shop(IdentityPage page) {
    final names = _names(context);
    final isAbout = page.identity.about != null && _open == names.length - 1;
    final isSearch = _words.isNotEmpty;
    final sellsAll = page.smallShop!.sellsAll;

    return [
      if (!isSearch)
        SliverToBoxAdapter(child: IdentityHead(page, isInSmallShop: true)),
      SliverToBoxAdapter(
        key: const ValueKey('search'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: LavkooSearchField(
            controller: _written,
            hint: getTranslated('search_in_this_small_shop', context)!,
            onSearch: _lookFor,
            onClear: () => _lookFor(''),
          ),
        ),
      ),
      if (isSearch)
        SmallShopGoodsList(
          key: _goods,
          slug: widget.slug,
          words: _words,
          scrolling: _scrolling,
          onSeeAll: _seeAll,
        )
      else ...[
        // One list alone has nothing to be told apart from.
        if (names.length > 2)
          SliverToBoxAdapter(
            child: LavkooTabs(
              labels: names,
              index: _open,
              onSelect: (at) => setState(() => _open = at),
            ),
          ),
        for (final (at, list) in page.lists.indexed)
          if (_open == 0 || _open == at + 1) ..._listed(list),
        if (_open == 0 && sellsAll)
          SmallShopGoodsList(
              key: _goods, slug: widget.slug, scrolling: _scrolling),
        if (page.lists.isEmpty && !sellsAll && !isAbout)
          SliverToBoxAdapter(
            child: LavkooEmpty(
                scene: LavkooScene.searchNone,
                title: getTranslated('nothing_in_this_shop_yet', context)!),
          ),
        if (_open == 0 || isAbout)
          if (page.identity.about case final about?)
            SliverToBoxAdapter(child: _About(about)),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 32)),
    ];
  }

  List<Widget> _listed(ChosenList list) => [
        SliverToBoxAdapter(child: ChosenHead(list)),
        LavkooProducts(
          products: [for (final one in list.products) one.product],
          card: (product) => ChosenCard(list.products
              .firstWhere((one) => identical(one.product, product))),
        ),
      ];
}

class _About extends StatelessWidget {
  const _About(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooHeading(getTranslated('about_them', context)!,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(words,
                textDirection: directionOf(words),
                textAlign: beginningOf(context),
                style: textRegular.copyWith(
                    fontSize: 15.5,
                    height: 1.6,
                    color: LavkooLook.of(context).palette.text)),
          ),
        ]),
      );
}
