import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/chosen_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_head.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_rail.dart';
import 'package:syriapharmacy/features/identities/widgets/share_an_address.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The page of a person or a shop: who they are, and the products they chose, each of which opens as anywhere in the shop.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key, required this.slug, required this.name});

  final String slug;

  /// What the page is called until it has come.
  final String name;

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  IdentityPage? _page;
  bool _isGone = false;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final answer = await sl<IdentityShop>().page(widget.slug);
    if (!mounted) return;
    setState(() {
      _isGone = answer.isGone;
      _hasFailed = answer.came == null && !answer.isGone;
      // What was read already stays where the shop could not be asked again.
      if (answer.came != null || answer.isGone) _page = answer.came;
    });
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;

    return LavkooPage(
      screen: 'person-or-shop',
      subject: {'slug': widget.slug},
      title: page?.identity.name ?? widget.name,
      onRefresh: _ask,
      isEmpty: _isGone,
      beginsWithItsName: page != null,
      actions: [
        if (page?.shareUrl case final address?) ShareAnAddress(address),
      ],
      slivers: [
        if (page != null) ...[
          SliverToBoxAdapter(child: IdentityHead(page)),
          for (final list in page.lists) ...[
            SliverToBoxAdapter(child: ChosenHead(list)),
            LavkooProducts(
              products: [for (final one in list.products) one.product],
              card: (product) => ChosenCard(list.products
                  .firstWhere((one) => identical(one.product, product))),
            ),
          ],
          if (page.alike.isNotEmpty) ...[
            SliverToBoxAdapter(
                child: LavkooHeading(
                    getTranslated('others_like_them', context)!,
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 12))),
            SliverToBoxAdapter(child: IdentityRail(page.alike)),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ] else
          SliverToBoxAdapter(
            child: _isGone
                ? LavkooEmpty(
                    scene: LavkooScene.searchNone,
                    title: getTranslated('page_no_longer_here', context)!)
                : _hasFailed
                    ? LavkooAskAgain(onAsk: _ask)
                    : const IdentityWaiting(),
          ),
      ],
    );
  }
}
