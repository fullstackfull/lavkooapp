import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A product's page while it is asked for: the stage with the photograph that travelled here from
/// its card, and bones where the words will stand.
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
    final photograph = image ?? '';

    return LavkooBones(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LavkooGallery(
          key: galleryKey,
          photoKey: photoKey,
          look: LavkooLook.of(context),
          heroTag: heroTag ?? 'product-on-its-way',
          photos: [if (photograph.isNotEmpty) photograph],
          corner: const SizedBox.shrink(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 100),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const LavkooBone(width: 92, height: 16),
            const SizedBox(height: 14),
            LavkooBone.line(26, share: .9),
            const SizedBox(height: 10),
            LavkooBone.line(26, share: .55),
            const SizedBox(height: 24),
            const LavkooBone(width: 168, height: 38),
            const SizedBox(height: 30),
            Row(children: [
              for (var pan = 0; pan < 4; pan++) ...[
                LavkooBone(
                    width: 40, height: 40, outline: RoundOutline.all(20)),
                const SizedBox(width: 12),
              ],
            ]),
            const SizedBox(height: 30),
            LavkooBone.line(16, share: .5),
            const SizedBox(height: 14),
            LavkooBone.line(16, share: .7),
          ]),
        ),
      ]),
    );
  }
}
