import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The bell has rung: a product that was waited for stands in the light again.
class RestockSheetWidget extends StatelessWidget {
  final NotificationBody? notificationBody;
  const RestockSheetWidget({super.key, this.notificationBody});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isBack = notificationBody?.status == 'product_restocked';

    return LavkooSheet(
      action: CustomButton(
          buttonText: getTranslated('view_product', context),
          onTap: () {
            Navigator.of(context).pop();
            RouterHelper.getProductDetailsRoute(
              action: RouteAction.push,
              productId: int.tryParse(notificationBody?.productId ?? ''),
              slug: notificationBody?.slug,
              isNotification: true,
            );
          }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooStage(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
            child: SizedBox(
              height: 210,
              child: Stack(clipBehavior: Clip.none, children: [
                Align(
                  alignment: Alignment.bottomCenter,
                  child: LavkooNiche(
                      width: 172,
                      height: 202,
                      isChosen: isBack,
                      child: CustomImageWidget(
                          image: notificationBody?.image ?? '',
                          width: 172,
                          height: 202)),
                ),
                const PositionedDirectional(
                    start: 0,
                    top: 0,
                    child: LavkooStill(LavkooScene.bell,
                        size: 76, hasHalo: false)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Text(
              getTranslated(
                  isBack
                      ? 'this_product_has_been_restock'
                      : 'this_product_has_been_updated',
                  context)!,
              style:
                  textBold.copyWith(fontSize: 15, color: look.garden.sandText)),
          const SizedBox(height: 4),
          LavkooName(notificationBody?.title ?? '',
              maxLines: 3,
              style: tajawalBlack.copyWith(
                  fontSize: 21, height: 1.4, color: look.palette.text)),
        ]),
      ),
    );
  }
}
