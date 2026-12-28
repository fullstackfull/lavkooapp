import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/widget/notification_dialog_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Something the shop wrote. While nobody has opened it, it stands out with its picture in a niche; once it was read, it is a line of its day.
class NotificationItemWidget extends StatelessWidget {
  const NotificationItemWidget({super.key, required this.notificationItem});

  final NotificationItem notificationItem;

  bool get _isNew => notificationItem.seen == null;

  void _open(BuildContext context) {
    context.read<NotificationController>().seenNotification(notificationItem.id!);
    showModalBottomSheet(
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        useSafeArea: true,
        context: context,
        builder: (_) =>
            NotificationDialogWidget(notificationModel: notificationItem));
  }

  @override
  Widget build(BuildContext context) =>
      _isNew ? _asLetter(context) : _asLine(context);

  Widget _asLetter(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      hint: getTranslated('not_read_yet', context),
      child: LavkooPane(
        margin: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 0, LavkooPage.gutter, 12),
        padding: const EdgeInsets.all(14),
        isUnderLamp: true,
        onTap: () => _open(context),
        child: Row(children: [
          LavkooNiche(
              width: 88, height: 112, child: NotificationPicture(notificationItem)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _title(context, 17, tajawalBlack),
                const SizedBox(height: 3),
                Text(notificationItem.description ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection:
                        directionOf(notificationItem.description ?? ''),
                    textAlign: beginningOf(context),
                    style: textRegular.copyWith(
                        fontSize: 14.5,
                        height: 1.55,
                        color: look.garden.secondInk)),
                const SizedBox(height: 8),
                Text(momentOf(notificationItem),
                    style: textBold.copyWith(
                        fontSize: 13.5,
                        height: 1.4,
                        color: look.garden.sandText)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _asLine(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: () => _open(context),
      outline: RoundOutline(look.innerCorners),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          LavkooMedal(size: 50, child: NotificationPicture(notificationItem)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _title(context, 15, textBold),
                Text(notificationItem.description ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection:
                        directionOf(notificationItem.description ?? ''),
                    textAlign: beginningOf(context),
                    style: textRegular.copyWith(
                        fontSize: 14,
                        height: 1.5,
                        color: look.palette.mutedText)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(hourOf(notificationItem),
              style: textRegular.copyWith(
                  fontSize: 13, color: look.palette.mutedText)),
        ]),
      ),
    );
  }

  Widget _title(BuildContext context, double size, TextStyle style) => Text(
      notificationItem.title ?? '',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textDirection: directionOf(notificationItem.title ?? ''),
      textAlign: beginningOf(context),
      style: style.copyWith(
          fontSize: size,
          height: 1.4,
          color: LavkooLook.of(context).palette.text));

  static DateTime? sentAt(NotificationItem item) =>
      DateTime.tryParse(item.createdAt ?? '')?.toLocal();

  static String hourOf(NotificationItem item) {
    final when = sentAt(item);
    return when == null ? '' : DateConverter.timeOf(when);
  }

  static String momentOf(NotificationItem item) {
    final when = sentAt(item);
    return when == null ? '' : DateConverter.shortMomentOf(when);
  }
}

/// The picture that was sent along, or the bell of the shop.
class NotificationPicture extends StatelessWidget {
  const NotificationPicture(this.item, {super.key});

  final NotificationItem item;

  @override
  Widget build(BuildContext context) {
    final picture = item.imageFullUrl?.path ?? '';

    return LayoutBuilder(
      builder: (context, room) => picture.isEmpty
          ? Center(
              child: LavkooStill(LavkooScene.bell, size: room.maxWidth * .72))
          : CustomImageWidget(
              image: picture,
              width: room.maxWidth,
              height: room.maxHeight,
              fit: BoxFit.cover),
    );
  }
}
