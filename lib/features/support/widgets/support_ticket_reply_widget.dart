import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/chat/domain/models/message_model.dart';
import 'package:syriapharmacy/features/chat/widgets/message_bubble_widget.dart';
import 'package:syriapharmacy/features/support/domain/models/support_reply_model.dart';

class SupportTicketReplyWidget extends StatelessWidget {
  final bool isMe;
  final String dateTime;
  final String? message;
  final SupportReplyModel replyModel;
  const SupportTicketReplyWidget(
      {super.key,
      required this.isMe,
      required this.dateTime,
      this.message,
      required this.replyModel});

  @override
  Widget build(BuildContext context) {
    final photos = replyModel.attachmentFullUrl ?? const [];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            TalkBubble(message ?? '', isMe: isMe, time: dateTime),
            if (photos.isNotEmpty) ...[
              const SizedBox(height: 8),
              MediaGridWidget(images: [
                for (final photo in photos)
                  Attachment(
                      type: 'image',
                      key: photo.key,
                      path: photo.path,
                      size: ''),
              ], isMe: isMe),
            ],
          ]),
    );
  }
}
