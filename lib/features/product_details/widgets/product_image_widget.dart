import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/screens/product_image_screen.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_sheet.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The product on its stage: its photographs, the heart that keeps it, and what can be looked into
/// before it is bought.
class ProductImageWidget extends StatelessWidget {
  const ProductImageWidget(
      {super.key,
      required this.choice,
      this.productImageKey,
      this.galleryKey,
      this.heroTag,
      this.arrivedAs});

  final ProductChoice choice;
  final GlobalKey? productImageKey;
  final Key? galleryKey;
  final String? heroTag;
  final String? arrivedAs;

  String get _tag => heroTag ?? 'product-image-${choice.product.id}';

  @override
  Widget build(BuildContext context) {
    final product = choice.product;
    final details = context.watch<ProductDetailsController>();
    final photos = product.imagesFullUrl ?? const [];
    final canOpen = photos.isNotEmpty && !(product.productImagesNull ?? false);

    return LavkooGallery(
      key: galleryKey,
      look: LavkooLook.of(context),
      heroTag: _tag,
      photoKey: productImageKey,
      arrivedAs: arrivedAs,
      photos: photos.isEmpty
          ? [product.thumbnailFullUrl?.path ?? '']
          : [for (final photo in photos) '${photo.path}'],
      current: details.imageSliderIndex ?? 0,
      onTurn: details.setImageSliderSelectedIndex,
      label: product.name,
      onOpen: canOpen ? () => _open(context, photos) : null,
      glow:
          choice.colour == null ? null : ShadePan.colourOf(choice.colour?.code),
      isGone: choice.isGone,
      corner: FavouriteButtonWidget(productId: product.id),
      inTheNiche: [
        if (choice.isGone) _Gone(),
        if (product.previewFileFullUrl?.path case final file?
            when product.productType == 'digital' && file.isNotEmpty)
          _Preview(
            onTap: () => PreviewSheet.open(context,
                url: file,
                name: product.name ?? '',
                file: product.previewFileFullUrl?.key ?? '',
                photo: product.thumbnailFullUrl?.path ?? ''),
          ),
      ],
    );
  }

  void _open(BuildContext context, List<ImageFullUrl> photos) {
    final motion = LavkooMotion.of(context);
    final product = choice.product;
    final maker = context.read<BrandController>().makerOf(product.brandId);
    Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: motion.duration * 1.3,
      reverseTransitionDuration: motion.duration * 1.1,
      pageBuilder: (context, _, __) => ProductImageScreen(
        title: withoutMaker(product.name ?? '', maker?.name ?? ''),
        imageList: photos,
        heroTag: _tag,
        initial: context.read<ProductDetailsController>().imageSliderIndex,
        onTurn: context
            .read<ProductDetailsController>()
            .setImageSliderSelectedIndex,
      ),
      transitionsBuilder: (_, way, __, child) =>
          FadeTransition(opacity: way, child: child),
    ));
  }
}

/// Over the photograph of a product nothing is left of.
class _Gone extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).night.palette;

    return PositionedDirectional(
      start: 0,
      end: 0,
      bottom: 18,
      child: Center(
        child: LavkooTag(
          getTranslated('out_of_stock', context) ?? '',
          color: palette.background,
          ink: palette.text,
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return PositionedDirectional(
      start: 0,
      end: 0,
      bottom: 14,
      child: Center(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: palette.surface,
              foregroundColor: palette.text,
              minimumSize: const Size(0, 44)),
          onPressed: onTap,
          icon: const Icon(Icons.visibility_outlined, size: 19),
          label: Text(getTranslated('preview', context) ?? ''),
        ),
      ),
    );
  }
}
