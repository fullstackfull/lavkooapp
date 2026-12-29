import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/widgets/talk.dart';
import 'package:syriapharmacy/features/chat/widgets/talk_head.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/support_reply_model.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_model.dart';
import 'package:syriapharmacy/features/support/widgets/request_road.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_reply_widget.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// What was written about one request, under its subject and how far it has come.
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
    super.initState();
    if (context.read<AuthController>().isLoggedIn()) _read();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _read() => context
      .read<SupportTicketController>()
      .getSupportTicketReplyList(context, widget.supportTicketModel.id);

  Future<void> _send(SupportTicketController support) async {
    final words = _controller.text;
    if (words.isEmpty && support.pickedImageFileStored.isEmpty) return;
    final answer = await support.sendReply(widget.supportTicketModel.id, words);
    if (answer.statusCode == 200 && mounted) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final support = context.watch<SupportTicketController>();
    final request = widget.supportTicketModel;

    return Scaffold(
      backgroundColor: LavkooLook.of(context).palette.background,
      body: LavkooGround(
        child: Column(children: [
          TalkHead(
            face: LavkooStill(sceneOf(request), size: 58, hasHalo: false),
            name: request.subject ?? '',
            nameLines: 3,
            note: aboutOf(context, request),
            foot: RequestRoad(status: request.status),
          ),
          Expanded(child: _said(support)),
          _composer(support),
        ]),
      ),
    );
  }

  Widget _said(SupportTicketController support) {
    final replies = support.supportReplyList;
    if (replies == null) {
      return Center(
        child: support.couldNotRead
            ? SingleChildScrollView(
                child: LavkooEmpty(
                    scene: LavkooScene.candleOut,
                    title: getTranslated('could_not_be_read', context)!,
                    action: CustomButton(
                        buttonText: getTranslated('try_again', context),
                        onTap: _read)),
              )
            : const LavkooRings(width: 72),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: replies.length,
      reverse: true,
      itemBuilder: (context, index) {
        final reply = replies[index];
        final isMe = _isMine(reply);

        return SupportTicketReplyWidget(
          message: isMe ? reply.customerMessage : reply.adminMessage,
          dateTime:
              DateConverter.shortMomentOf(DateTime.parse(reply.createdAt!)),
          isMe: isMe,
          replyModel: reply,
        );
      },
    );
  }

  bool _isMine(SupportReplyModel reply) =>
      reply.adminId != '1' || reply.customerMessage != null;

  Widget _composer(SupportTicketController support) {
    final pictures = support.pickedImageFileStored;

    return TalkComposer(
      controller: _controller,
      hint: getTranslated('type_here', context)!,
      isBusy: support.isLoading,
      hasMore: pictures.isNotEmpty,
      onAttach: () => support.pickMultipleImage(false),
      onSend: () => _send(support),
      above: [
        if (pictures.isNotEmpty) ...[
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              itemCount: pictures.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => TalkPicture(
                  onRemove: () => support.pickMultipleImage(true, index: index),
                  child: Image.file(File(pictures[index].path),
                      fit: BoxFit.cover)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: MediaGuidanceWidget(of: 'refund_photo'),
          ),
        ],
      ],
    );
  }
}
