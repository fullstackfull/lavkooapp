import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';

class NotificationDialogWidget extends StatelessWidget {
  final NotificationItem notificationModel;
  const NotificationDialogWidget({super.key, required this.notificationModel});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final picture = notificationModel.imageFullUrl?.path ?? '';

    return LavkooSheet(
      title: notificationModel.title,
      trailing: LavkooRoundButton(
          icon: Icons.close_rounded,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onTap: () => Navigator.of(context).pop()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (picture.isNotEmpty) ...[
            ClipRRect(
              borderRadius: look.innerCorners,
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: ColoredBox(
                  color: look.palette.surfaceAlt,
                  child: CustomImageWidget(image: picture, fit: BoxFit.contain),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(notificationModel.description ?? '',
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.7, color: look.palette.text)),
        ]),
      ),
    );
  }
}
