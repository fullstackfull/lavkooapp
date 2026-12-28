import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/support/domain/models/support_reply_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_model.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_reply_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_app_bar_widget.dart';
import 'package:provider/provider.dart';

class SupportConversationScreen extends StatefulWidget {
  final SupportTicketModel supportTicketModel;
  const SupportConversationScreen(
      {super.key, required this.supportTicketModel});

  @override
  State<SupportConversationScreen> createState() =>
      _SupportConversationScreenState();
}

class _SupportConversationScreenState extends State<SupportConversationScreen> {
  final TextEditingController _controller = TextEditingController();
  @override
  void initState() {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<SupportTicketController>(context, listen: false)
          .getSupportTicketReplyList(context, widget.supportTicketModel.id);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final support = context.watch<SupportTicketController>();
    final replies = support.supportReplyList;
    bool isMine(SupportReplyModel reply) =>
        reply.adminId != '1' || reply.customerMessage != null;

    return Scaffold(
      backgroundColor: LavkooLook.of(context).palette.background,
      appBar: CustomAppBar(title: widget.supportTicketModel.subject),
      body: Column(children: [
        Expanded(
          child: replies == null
              ? const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child: LavkooSkeleton(count: 5, height: 64, hasPicture: false))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: replies.length,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final reply = replies[index];
                    final isMe = isMine(reply);

                    return SupportTicketReplyWidget(
                      message:
                          isMe ? reply.customerMessage : reply.adminMessage,
                      dateTime: DateConverter.localDateToIsoStringAMPM(
                          DateTime.parse(reply.createdAt!)),
                      isMe: isMe,
                      replyModel: reply,
                    );
                  }),
        ),
        TalkComposer(
          controller: _controller,
          hint: getTranslated('type_here', context) ?? '',
          isBusy: support.isLoading,
          hasMore: support.pickedImageFileStored.isNotEmpty,
          onAttach: () => support.pickMultipleImage(false),
          onSend: () {
            if (_controller.text.isEmpty &&
                support.pickedImageFileStored.isEmpty) {
              return;
            }
            support.sendReply(widget.supportTicketModel.id, _controller.text);
            _controller.text = '';
          },
          above: [
            if (support.pickedImageFileStored.isNotEmpty)
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  itemCount: support.pickedImageFileStored.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => TalkPicture(
                    onRemove: () =>
                        support.pickMultipleImage(true, index: index),
                    child: Image.file(
                        File(support.pickedImageFileStored[index].path),
                        fit: BoxFit.cover),
                  ),
                ),
              ),
            if (support.pickedImageFileStored.isNotEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: MediaGuidanceWidget(of: 'refund_photo'),
              ),
          ],
        ),
      ]),
    );
  }
}
