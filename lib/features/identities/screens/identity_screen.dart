import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_photo_tile.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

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
        if (page?.shareUrl case final address?)
          Builder(
            builder: (context) => LavkooRoundGlass(
              icon: Icons.ios_share_rounded,
              label: getTranslated('share', context)!,
              onTap: () {
                // An iPad opens the sheet beside the button that was touched.
                final button = context.findRenderObject()! as RenderBox;
                SharePlus.instance.share(ShareParams(
                    text: address,
                    sharePositionOrigin:
                        button.localToGlobal(Offset.zero) & button.size));
              },
            ),
          ),
      ],
      slivers: [
        if (page != null) ...[
          SliverToBoxAdapter(child: _Head(page)),
          for (final list in page.lists) ...[
            SliverToBoxAdapter(child: _ListHead(list)),
            LavkooProducts(
              products: [for (final one in list.products) one.product],
              card: (product) => _Chosen(list.products
                  .firstWhere((one) => identical(one.product, product))),
            ),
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
                    : const _Waiting(),
          ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.page);

  final IdentityPage page;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final identity = page.identity;
    final palette = look.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (identity.cover != null)
          AspectRatio(
            aspectRatio:
                1.25 / MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
            child: LavkooPhotoTile(
              photo: IdentityPhoto(identity, isScene: true, drawnWidth: 360),
              words: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (identity.avatar != null) ...[
                  SizedBox(
                    width: 72,
                    height: 88,
                    child: LavkooWindow(
                      outline: identityOutline(context, identity.shape),
                      child: IdentityPhoto(identity, drawnWidth: 72),
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(child: _Who(identity, isCentred: false)),
              ]),
            ),
          )
        else ...[
          Center(
            child: SizedBox(
              width: 156,
              height: 190,
              child: LavkooWindow(
                outline: identity.shape == 'round'
                    ? const NicheOutline()
                    : identityOutline(context, identity.shape),
                child: IdentityPhoto(identity, drawnWidth: 156),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Who(identity, isCentred: true),
        ],
        if (identity.about case final about?)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text(about,
                textDirection: directionOf(about),
                style: textRegular.copyWith(
                    fontSize: 15.5, height: 1.6, color: palette.text)),
          ),
        if (identity.video case final film?)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: LavkooButton(
              look: look,
              isQuiet: true,
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: getTranslated('watch_the_film', context)!,
              onTap: () => unawaited(launchUrl(Uri.parse(film),
                      mode: LaunchMode.externalApplication)
                  .catchError((_) => false)),
            ),
          ),
        if (page.shopSlug case final shop?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: LavkooButton(
              look: look,
              isQuiet: true,
              icon: const Icon(Icons.storefront_outlined, size: 20),
              label: getTranslated('visit_store', context)!,
              onTap: () => RouterHelper.getTopSellerRoute(
                  slug: shop, name: identity.name),
            ),
          ),
      ]),
    );
  }
}

class _Who extends StatelessWidget {
  const _Who(this.identity, {required this.isCentred});

  final Identity identity;
  final bool isCentred;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final side = isCentred ? TextAlign.center : beginningOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (identity.typeLabel case final type?)
          Text(type,
              textAlign: side,
              style: textMedium.copyWith(
                  fontSize: 14, height: 1.5, color: look.garden.sandText)),
        IdentityName(identity, size: 24, isCentred: isCentred),
        if (identity.headline case final headline?)
          Text(headline,
              textAlign: side,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.5, color: look.palette.mutedText)),
      ],
    );
  }
}

class _ListHead extends StatelessWidget {
  const _ListHead(this.list);

  final ChosenList list;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (list.title.isNotEmpty)
            LavkooHeading(list.title,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4)),
          if (list.intro case final intro?)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(intro,
                  textAlign: beginningOf(context),
                  style: textRegular.copyWith(
                      fontSize: 15,
                      height: 1.5,
                      color: LavkooLook.of(context).palette.mutedText)),
            ),
        ]),
      );
}

/// A product as anywhere in the shop, with its step above it and what they say of it below.
class _Chosen extends StatelessWidget {
  const _Chosen(this.one);

  final ChosenProduct one;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (one.step case final step?)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
          child: Text(step,
              textAlign: beginningOf(context),
              style: textBold.copyWith(
                  fontSize: 15, height: 1.4, color: look.garden.sandText)),
        ),
      ProductWidget(productModel: one.product, productNameLine: 2),
      if (one.says case final says?)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 14),
          child: Text(says,
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.5, color: look.palette.mutedText)),
        ),
    ]);
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Column(children: [
            const AspectRatio(aspectRatio: 1.25, child: LavkooBone()),
            const SizedBox(height: 20),
            LavkooBone.line(20, share: .6),
            const SizedBox(height: 10),
            LavkooBone.line(16),
          ]),
        ),
      );
}
