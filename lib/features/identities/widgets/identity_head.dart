import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_photo_tile.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/follow_them.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_networks.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// Who a page is about: their scene with the portrait and the name at its foot, or the portrait alone, and what they say of themselves.
class IdentityHead extends StatelessWidget {
  const IdentityHead(this.page, {super.key, this.isInSmallShop = false});

  final IdentityPage page;

  /// Whether it stands in their small shop, which has a place of its own for what they say and leads to no other shop.
  final bool isInSmallShop;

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
        if (!isInSmallShop) FollowThem(page),
        IdentityNetworks(identity.networks, isCentred: identity.cover == null),
        if (identity.about case final about? when !isInSmallShop)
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
        if (page.smallShop case final own? when !isInSmallShop)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: LavkooButton(
              look: look,
              icon: const Icon(Icons.storefront_outlined, size: 20),
              label: getTranslated('shop_of_name', context)!
                  .replaceFirst('{name}', keptApart(own.name)),
              onTap: () => RouterHelper.getSmallShopRoute(
                  action: RouteAction.push, slug: own.slug, name: own.name),
            ),
          ),
        if (page.shopSlug case final shop? when !isInSmallShop)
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

/// The page of somebody while it is on its way.
class IdentityWaiting extends StatelessWidget {
  const IdentityWaiting({super.key});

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
