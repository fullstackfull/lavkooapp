import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/home/widgets/home_sections.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/widgets/banner_shimmer.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:provider/provider.dart';

class BannersWidget extends StatelessWidget {
  const BannersWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BannerController>();
    final banners = controller.mainBannerList;
    if (banners == null) {
      return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16), child: BannerShimmer());
    }
    if (banners.isEmpty) return const SizedBox.shrink();
    final look = LavkooLook.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final moves = LavkooMotion.of(context).duration > Duration.zero;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(children: [
        CarouselSlider.builder(
          options: CarouselOptions(
              height: width < 600 ? (width - 32) / 1.1 : width / 2.4,
              viewportFraction: 1,
              autoPlay: moves && banners.length > 1,
              autoPlayInterval: const Duration(seconds: 6),
              pauseAutoPlayOnTouch: true,
              pauseAutoPlayOnManualNavigate: true,
              enableInfiniteScroll: banners.length > 1,
              onPageChanged: (index, _) => controller.setCurrentIndex(index)),
          itemCount: banners.length,
          itemBuilder: (context, index, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: look.cardCorners,
              child: Material(
                color: look.palette.surfaceAlt,
                child: InkWell(
                  onTap: () => controller.openBanner(context, banners[index]),
                  child: CustomImageWidget(
                      image: '${banners[index].imageUrl}',
                      width: double.infinity,
                      height: double.infinity),
                ),
              ),
            ),
          ),
        ),
        if (banners.length > 1) ...[
          const SizedBox(height: 10),
          HomeDots(count: banners.length, index: controller.currentIndex ?? 0),
        ],
        const SizedBox(height: 16),
      ]),
    );
  }
}
