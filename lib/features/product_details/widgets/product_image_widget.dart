import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/enums/preview_type.dart';
import 'package:syriapharmacy/features/product_details/screens/product_image_screen.dart';
import 'package:syriapharmacy/features/product_details/widgets/audio_preview.dart';
import 'package:syriapharmacy/features/product_details/widgets/download_preview_file.dart';
import 'package:syriapharmacy/features/product_details/widgets/image_preview.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/features/product_details/widgets/pdf_preview_flutter.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/product_details/widgets/video_preview.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class ProductImageWidget extends StatelessWidget {
  final ProductDetailsModel? productModel;
  final bool fromFlashDeals;
  final GlobalKey? productImageKey;
  final Key? galleryKey;
  final String? heroTag;
  final String? arrivedAs;
  const ProductImageWidget(
      {super.key,
      required this.productModel,
      required this.fromFlashDeals,
      this.productImageKey,
      this.galleryKey,
      this.heroTag,
      this.arrivedAs});

  @override
  Widget build(BuildContext context) {
    if (productModel == null) return const SizedBox.shrink();
    final photos = productModel!.imagesFullUrl ?? const [];

    return Consumer<ProductDetailsController>(
        builder: (context, details, _) =>
            _worn(context, LavkooLook.of(context), photos, details));
  }

  Widget _worn(BuildContext context, LavkooLook look,
      List<ImageFullUrl> photos, ProductDetailsController productController) {
    final preview = productModel!.previewFileFullUrl;
    final hasPreview = productModel!.productType == 'digital' &&
        (preview?.path?.isNotEmpty ?? false);

    return LavkooGallery(
      key: galleryKey,
      look: look,
      heroTag: heroTag ?? 'product-image-${productModel!.id}',
      photoKey: productImageKey,
      arrivedAs: arrivedAs,
      photos: photos.isEmpty
 ? [productModel!.thumbnailFullUrl?.path ?? '']
 : [for (final photo in photos) '${photo.path}'],
      current: productController.imageSliderIndex ?? 0,
      onTurn: productController.setImageSliderSelectedIndex,
      label: productModel!.name,
      onOpen: photos.isEmpty || (productModel!.productImagesNull ?? false)
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => ProductImageScreen(
                    title: getTranslated('product_image', context),
                    imageList: photos),
              )),
      above: [
        if (fromFlashDeals)
 PositionedDirectional(
 start: 16,
 bottom: 14,
 child: Image.asset(Images.flashDeal, scale: 2.4)),
        if (hasPreview)
          PositionedDirectional(
            end: 14,
            bottom: 14,
            child: ActionChip(
              avatar: Icon(Icons.visibility_outlined,
                  size: 18, color: look.palette.text),
              label: Text(getTranslated('preview', context) ?? ''),
              onPressed: () => _showPreview(preview!.path!,
                  productModel?.name ?? '', preview.key ?? '', context),
            ),
          ),
      ],
    );
  }

  void _showPreview(
      String url, String productName, String fileName, BuildContext context) {
    PreviewType type =
        Provider.of<ProductDetailsController>(context, listen: false)
            .getFileType(url);

    showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
            insetPadding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: (type == PreviewType.pdf)
                ? PdfPreview(url: url, fileName: productName)
                : (type == PreviewType.image)
                    ? ImagePreview(url: url, fileName: productName)
                    : (type == PreviewType.video)
                        ? VideoPreview(url: url, fileName: productName)
                        : (type == PreviewType.audio)
                            ? AudioPreview(url: url, fileName: productName)
                            : (type == PreviewType.others)
                                ? DownloadPreview(url: url, fileName: fileName)
                                : const SizedBox(),
          );
        });
  }
}
