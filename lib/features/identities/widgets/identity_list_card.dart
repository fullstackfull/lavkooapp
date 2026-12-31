import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A list of products of somebody as one card: its first pictures, its name, and whose it is.
class IdentityListCard extends StatelessWidget {
  const IdentityListCard(this.list, {super.key});

  final IdentityProductList list;

  static double widthIn(double page) => (page * .66).clamp(214, 290);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      onTap: () =>
          RouterHelper.getIdentityRoute(slug: list.by.slug, name: list.by.name),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(aspectRatio: 5 / 4, child: _Pictures(list.pictures)),
        const SizedBox(height: 12),
        Text(list.title,
            textAlign: beginningOf(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textBold.copyWith(
                fontSize: 17, height: 1.4, color: look.palette.text)),
        const SizedBox(height: 2),
        Text(list.by.name,
            textAlign: beginningOf(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textRegular.copyWith(
                fontSize: 15, height: 1.4, color: look.palette.mutedText)),
        if (list.products > 0)
          Text(countedWords(context, list.products, 'items'),
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.4, color: look.palette.mutedText)),
      ]),
    );
  }
}

/// One picture large and up to three beside it.
class _Pictures extends StatelessWidget {
  const _Pictures(this.pictures);

  final List<String> pictures;

  @override
  Widget build(BuildContext context) {
    final others = pictures.skip(1).take(3).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (pictures.isNotEmpty) Expanded(flex: 2, child: _one(pictures.first)),
        if (others.isNotEmpty) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (at, other) in others.indexed) ...[
                    if (at > 0) const SizedBox(height: 6),
                    Expanded(child: _one(other)),
                  ],
                ]),
          ),
        ],
      ]),
    );
  }

  static Widget _one(String picture) =>
      CustomImageWidget(image: picture, fit: BoxFit.cover, drawnWidth: 190);
}
