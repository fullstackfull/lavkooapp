import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/widget/notification_item_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the shop wrote, opened: its picture as wide as the sheet, and under it all it says.
class NotificationDialogWidget extends StatelessWidget {
  const NotificationDialogWidget({super.key, required this.notificationModel});

  final NotificationItem notificationModel;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final picture = notificationModel.imageFullUrl?.path ?? '';
    final title = notificationModel.title ?? '';
    final words = notificationModel.description ?? '';

    return LavkooSheet(
      title: NotificationItemWidget.momentOf(notificationModel),
      scene: picture.isEmpty ? LavkooScene.bell : null,
      trailing: LavkooRoundButton(
          icon: Icons.close_rounded,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onTap: () => Navigator.of(context).pop()),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (picture.isNotEmpty)
            LavkooWindow(
              outline: RoundOutline(look.cardCorners),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: CustomImageWidget(image: picture, fit: BoxFit.contain),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
            child: Text(title,
                textDirection: directionOf(title),
                textAlign: beginningOf(context),
                style: tajawalBlack.copyWith(
                    fontSize: 22, height: 1.4, color: look.palette.text)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(words,
                textDirection: directionOf(words),
                textAlign: beginningOf(context),
                style: textRegular.copyWith(
                    fontSize: 16, height: 1.75, color: look.palette.text)),
          ),
        ]),
      ),
    );
  }
}
