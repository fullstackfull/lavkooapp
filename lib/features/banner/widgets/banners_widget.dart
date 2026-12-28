import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

class BannersWidget extends StatelessWidget {
  const BannersWidget({super.key});

  static double _heightOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width < 600 ? (width - 32) / 1.1 : width / 2.4;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BannerController>();
    final banners = controller.mainBannerList;
    final height = _heightOf(context);
    final outline = RoundOutline(LavkooLook.of(context).stageCorners);
    if (banners == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        child: LavkooBones(child: LavkooBone(height: height, outline: outline)),
      );
    }
    if (banners.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(children: [
        CarouselSlider.builder(
          options: CarouselOptions(
              height: height,
              viewportFraction: 1,
              autoPlay:
                  LavkooMotion.of(context).allowsAutoplay && banners.length > 1,
              autoPlayInterval: const Duration(seconds: 6),
              pauseAutoPlayOnTouch: true,
              pauseAutoPlayOnManualNavigate: true,
              enableInfiniteScroll: banners.length > 1,
              onPageChanged: (index, _) => controller.setCurrentIndex(index)),
          itemCount: banners.length,
          itemBuilder: (context, index, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LavkooPress(
              outline: outline,
              onTap: () => controller.openBanner(context, banners[index]),
              child: LavkooWindow(
                outline: outline,
                child: CustomImageWidget(
                    image: '${banners[index].imageUrl}',
                    width: double.infinity,
                    height: double.infinity),
              ),
            ),
          ),
        ),
        if (banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: ThemeCarouselDots(
                count: banners.length,
                activeIndex: controller.currentIndex ?? 0),
          ),
        const SizedBox(height: 16),
      ]),
    );
  }
}
