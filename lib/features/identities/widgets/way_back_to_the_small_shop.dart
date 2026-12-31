import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Over the basket and the checkout of the shop, for whoever came out of a small shop: the way back, and who sells. It wears the look of the
/// app and takes no place for anybody else.
class WayBackToTheSmallShop extends StatelessWidget {
  const WayBackToTheSmallShop({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: SmallShops.changes,
        builder: (context, _, __) => switch (SmallShops.wayBack) {
          null => const SizedBox.shrink(),
          final shop => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _Line(shop,
                  note: getTranslated('each_product_names_its_seller', context),
                  isLeft: true),
            ),
        },
      );
}

/// Under the photographs of a product that was opened in the small shop of [slug].
class WayBackFromAProduct extends StatelessWidget {
  const WayBackFromAProduct({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) => switch (SmallShops.of(slug)) {
        null => const SizedBox.shrink(),
        final shop => Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: _Line(shop),
          ),
      };
}

class _Line extends StatelessWidget {
  const _Line(this.shop, {this.note, this.isLeft = false});

  final SmallShop shop;
  final String? note;

  /// Whether the line can be taken away.
  final bool isLeft;

  static const double _photo = 40;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final outline = RoundOutline(look.cardCorners);
    final way = getTranslated('back_to_the_shop_of', context)!
        .replaceFirst('{name}', keptApart(shop.name));

    return DecoratedBox(
      decoration: PaneDecoration.of(look, outline: outline),
      child: Row(children: [
        Expanded(
          child: LavkooPress(
            onTap: () => SmallShops.goBack(context, shop),
            outline: outline,
            child: Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
              child: Row(children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: _photo,
                    child: LavkooWindow(
                      outline: RoundOutline.all(_photo / 2),
                      child: IdentityPhoto(shop.identity, drawnWidth: _photo),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(way,
                          style: textBold.copyWith(
                              fontSize: 15,
                              height: 1.4,
                              color: palette.primary)),
                      if (note case final note?)
                        Text(note,
                            style: textRegular.copyWith(
                                fontSize: 14,
                                height: 1.4,
                                color: palette.mutedText)),
                    ],
                  ),
                ),
                if (!isLeft)
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 15, color: palette.mutedText),
              ]),
            ),
          ),
        ),
        if (isLeft)
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Icon(Icons.close_rounded, size: 20, color: palette.mutedText),
            onPressed: SmallShops.leave,
          ),
      ]),
    );
  }
}
