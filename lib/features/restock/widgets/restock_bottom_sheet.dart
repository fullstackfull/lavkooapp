import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

class RestockSheetWidget extends StatefulWidget {
  final NotificationBody? notificationBody;
  const RestockSheetWidget({super.key, this.notificationBody});

  @override
  RestockSheetWidgetState createState() => RestockSheetWidgetState();
}

class RestockSheetWidgetState extends State<RestockSheetWidget> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooSheet(
      action: CustomButton(
          buttonText: getTranslated('view_product', context),
          onTap: () {
            Navigator.of(context).pop();
            RouterHelper.getProductDetailsRoute(
              action: RouteAction.push,
              productId: int.tryParse(widget.notificationBody?.productId ?? ''),
              slug: widget.notificationBody?.slug,
              isNotification: true,
            );
          }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          ClipRRect(
            borderRadius: look.cardCorners,
            child: CustomImageWidget(
                image: widget.notificationBody?.image ?? '',
                height: 150,
                width: 150,
                fit: BoxFit.cover),
          ),
          const SizedBox(height: 18),
          LavkooStatus(
              getTranslated(
                  widget.notificationBody?.status == 'product_restocked'
                      ? 'this_product_has_been_restock'
                      : 'this_product_has_been_updated',
                  context)!,
              tone: LavkooTone.good),
          const SizedBox(height: 12),
          Text(widget.notificationBody?.title ?? '',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 19, height: 1.4, color: look.palette.text)),
        ]),
      ),
    );
  }
}
