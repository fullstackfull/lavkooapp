import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:provider/provider.dart';

class SingleBannersWidget extends StatelessWidget {
  final BannerModel? bannerModel;
  final double? height;
  final bool noRadius;
  const SingleBannersWidget(
      {super.key, this.bannerModel, this.height, this.noRadius = false});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final corners = noRadius ? BorderRadius.zero : look.cardCorners;

    return ClipRRect(
      borderRadius: corners,
      child: Material(
        color: look.palette.surfaceAlt,
        child: InkWell(
          onTap: () =>
              context.read<BannerController>().openBanner(context, bannerModel),
          child: SizedBox(
            width: double.infinity,
            height: height ?? MediaQuery.sizeOf(context).width / 2.2,
            child: CustomImageWidget(
                image: '${bannerModel?.imageUrl}',
                width: double.infinity,
                height: double.infinity),
          ),
        ),
      ),
    );
  }
}
