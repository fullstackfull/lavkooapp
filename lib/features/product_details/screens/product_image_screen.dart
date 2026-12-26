import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';

import 'package:syriapharmacy/utill/images.dart';


class ProductImageScreen extends StatefulWidget {
  final String? title;
  final List<ImageFullUrl>? imageList;
  const ProductImageScreen(
      {super.key, required this.title, required this.imageList});

  @override
  ProductImageScreenState createState() => ProductImageScreenState();
}

class ProductImageScreenState extends State<ProductImageScreen> {
  int? pageIndex;
  PageController? _pageController;

  @override
  void initState() {
    super.initState();
    pageIndex = Provider.of<ProductDetailsController>(context, listen: false)
            .imageSliderIndex ??
        0;
    _pageController = PageController(initialPage: pageIndex ?? 0);
  }

  void _show(int index) {
    final motion = LavkooMotion.of(context);
    _pageController!
        .animateToPage(index, duration: motion.duration, curve: motion.curve);
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final pictures = widget.imageList!;

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(children: [
        Positioned.fill(
          child: PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (BuildContext context, int index) {
              final path = pictures[index].path;
              final showNetworkImage = path != null && path.trim().isNotEmpty;

              return PhotoViewGalleryPageOptions(
                imageProvider: showNetworkImage
                    ? CachedNetworkImageProvider(path)
                    : const AssetImage(Images.placeholder) as ImageProvider,
                initialScale: PhotoViewComputedScale.contained,
                heroAttributes: PhotoViewHeroAttributes(tag: index.toString()),
              );
            },
            backgroundDecoration: BoxDecoration(color: palette.background),
            itemCount: pictures.length,
            loadingBuilder: (context, event) => Center(
              child: SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: palette.accent,
                    value: switch (event?.expectedTotalBytes) {
                      null || 0 => null,
                      final whole => event!.cumulativeBytesLoaded / whole,
                    }),
              ),
            ),
            pageController: _pageController,
            onPageChanged: (int index) => setState(() => pageIndex = index),
          ),
        ),
        Positioned(
          top: 0,
          left: 16,
          right: 16,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                LavkooRoundButton(
                    icon: Icons.close_rounded,
                    label:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onTap: () => Navigator.of(context).maybePop()),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(widget.title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textBold.copyWith(
                          fontSize: 16, color: palette.text)),
                ),
                const SizedBox(width: 12),
                Text('${pageIndex! + 1} / ${pictures.length}',
                    textDirection: TextDirection.ltr,
                    style: textMedium.copyWith(
                        fontSize: 14, color: palette.mutedText)),
              ]),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: pictures.length < 2
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(children: [
                  LavkooRoundButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      label: getTranslated('previous', context) ?? '',
                      onTap:
                          pageIndex! > 0 ? () => _show(pageIndex! - 1) : null),
                  Expanded(
                    child: SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: pictures.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) => Semantics(
                          button: true,
                          selected: index == pageIndex,
                          label: '${index + 1}',
                          child: InkWell(
                            onTap: () => _show(index),
                            borderRadius: look.innerCorners,
                            child: AnimatedContainer(
                              duration: LavkooMotion.of(context).duration,
                              width: 64,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: look.innerCorners,
                                border: Border.all(
                                    width: 2,
                                    color: index == pageIndex
                                        ? palette.primary
                                        : palette.border),
                              ),
                              child: ClipRRect(
                                borderRadius: look.innerCorners,
                                child: CustomImageWidget(
                                    image: '${pictures[index].path}',
                                    fit: BoxFit.cover),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  LavkooRoundButton(
                      icon: Icons.arrow_forward_ios_rounded,
                      label: getTranslated('next', context) ?? '',
                      onTap: pageIndex! < pictures.length - 1
                          ? () => _show(pageIndex! + 1)
                          : null),
                ]),
              ),
            ),
    );
  }
}
