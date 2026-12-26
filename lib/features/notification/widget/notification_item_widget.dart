import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/notification/widget/notification_dialog_widget.dart';
import 'package:provider/provider.dart';

class NotificationItemWidget extends StatelessWidget {
  final NotificationItem notificationItem;
  final int index;
  const NotificationItemWidget(
      {super.key, required this.notificationItem, required this.index});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final notifications = context.watch<NotificationController>();
    final isNew = notificationItem.seen == null;
    final written = notificationItem.createdAt ?? '';

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_willShowDate(index, notifications.notificationModel?.notification))
        LavkooHeading(DateConverter.getRelativeDateStatus(written, context),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10)),
      LavkooPanel(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        color: isNew ? palette.surfaceAlt : null,
        onTap: () {
          notifications.seenNotification(notificationItem.id!);
          showModalBottomSheet(
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              context: context,
              builder: (context) => NotificationDialogWidget(
                  notificationModel: notificationItem));
        },
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: (notificationItem.imageFullUrl?.path ?? '').isEmpty
                ? const LavkooMark(
                    icon: Icons.notifications_none_rounded, size: 52)
                : CustomImageWidget(
                    width: 52,
                    height: 52,
                    image: notificationItem.imageFullUrl!.path!),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(notificationItem.title ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: (isNew ? textBold : textMedium).copyWith(
                          fontSize: 15, height: 1.4, color: palette.text)),
                ),
                if (isNew) ...[
                  const SizedBox(width: 8),
                  Semantics(
                    label: getTranslated('not_read_yet', context),
                    child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                            color: palette.accent, shape: BoxShape.circle)),
                  ),
                ],
              ]),
              const SizedBox(height: 2),
              Text(notificationItem.description ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textRegular.copyWith(
                      fontSize: 13.5, height: 1.55, color: palette.mutedText)),
              const SizedBox(height: 4),
              Text(
                  written.isEmpty
                      ? ''
                      : DateConverter.timeOf(
                          DateConverter.isoStringToLocalDate(written)),
                  style: textRegular.copyWith(
                      fontSize: 12, color: palette.mutedText)),
            ]),
          ),
        ]),
      ),
    ]);
  }

  bool _willShowDate(int index, List<NotificationItem>? notificationList) {
    if (notificationList?.isEmpty ?? true) return false;
    if (index == 0) return true;

    final currentSupportTicket = notificationList?[index];
    final currentSupportTicketDate =
        DateTime.tryParse(currentSupportTicket?.createdAt ?? '');

    final previousSupportTicket = notificationList?[index - 1];
    final previousSupportTicketDate =
        DateTime.tryParse(previousSupportTicket?.createdAt ?? '');

    return currentSupportTicketDate?.day != previousSupportTicketDate?.day;
  }
}
