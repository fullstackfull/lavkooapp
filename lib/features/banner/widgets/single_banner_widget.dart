import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

class SingleBannersWidget extends StatelessWidget {
  final BannerModel? bannerModel;
  final double? height;
  const SingleBannersWidget({super.key, this.bannerModel, this.height});

  @override
  Widget build(BuildContext context) {
    final outline = RoundOutline(LavkooLook.of(context).cardCorners);

    return LavkooPress(
      outline: outline,
      onTap: () =>
          context.read<BannerController>().openBanner(context, bannerModel),
      child: SizedBox(
        width: double.infinity,
        height: height ?? MediaQuery.sizeOf(context).width / 2.2,
        child: LavkooWindow(
          outline: outline,
          child: CustomImageWidget(
              image: '${bannerModel?.imageUrl}',
              width: double.infinity,
              height: double.infinity),
        ),
      ),
    );
  }
}
