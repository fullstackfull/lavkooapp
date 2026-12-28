import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A product's page while it is asked for: the photograph that travelled here from its card, and
/// bones where the words will stand.
class ProductDetailsShimmer extends StatelessWidget {
  const ProductDetailsShimmer(
      {super.key, this.heroTag, this.image, this.galleryKey, this.photoKey});

  final String? heroTag;

  /// Those of the page's own gallery, which takes the place of this one.
  final Key? galleryKey;
  final Key? photoKey;

  /// Unknown where the page was opened from a link.
  final String? image;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final photograph = image ?? '';

    return LavkooBones(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (photograph.isEmpty)
          LavkooBone(
              height: MediaQuery.sizeOf(context).width,
              outline: const RoundOutline(BorderRadius.zero))
        else
          LavkooGallery(
              key: galleryKey,
              photoKey: photoKey,
              look: look,
              heroTag: heroTag ?? 'product-on-its-way',
              photos: [photograph]),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 26, 16, 100),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LavkooBone.line(22, share: .9),
            const SizedBox(height: 10),
            LavkooBone.line(22, share: .55),
            const SizedBox(height: 22),
            const LavkooBone(width: 150, height: 32),
            const SizedBox(height: 26),
            LavkooBone(height: 116, outline: RoundOutline(look.cardCorners)),
            const SizedBox(height: 12),
            LavkooBone(height: 88, outline: RoundOutline(look.cardCorners)),
          ]),
        ),
      ]),
    );
  }
}
