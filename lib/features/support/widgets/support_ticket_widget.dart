import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_entries.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/request_kind.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_model.dart';
import 'package:syriapharmacy/features/support/widgets/request_road.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The name of what a request is about, in the reader's words where the shop's own are known.
String aboutOf(BuildContext context, SupportTicketModel request) =>
    switch (RequestKind.of(request.type)) {
      final kind? => getTranslated(kind.words, context)!,
      null => request.type ?? '',
    };

LavkooScene sceneOf(SupportTicketModel request) =>
    RequestKind.of(request.type)?.scene ?? LavkooScene.chat;

String _momentOf(BuildContext context, SupportTicketModel request) {
  final at = DateTime.tryParse(request.createdAt ?? '')?.toLocal();
  return at == null
      ? ''
      : '${dayInWords(context, at)} ${DateConverter.timeOf(at)}';
}

void _talkAbout(SupportTicketModel request) =>
    RouterHelper.getSupportConversationRoute(
        action: RouteAction.push, supportTicketModel: request);

/// Asks once more before a request goes with everything that was written in it.
void askToDelete(BuildContext context, SupportTicketModel request) {
  final support = context.read<SupportTicketController>();

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheet) => LavkooConfirm(
      scene: LavkooScene.chat,
      title: getTranslated('delete_request_title', sheet)!,
      note: getTranslated('delete_request_note', sheet),
      confirm: getTranslated('delete', sheet)!,
      isDanger: true,
      onConfirm: () {
        Navigator.of(sheet).pop();
        support.deleteSupportTicket(request.id);
      },
    ),
  );
}

/// The way to it, a small bin where the request ends.
class _DeleteRequest extends StatelessWidget {
  const _DeleteRequest(this.request);

  final SupportTicketModel request;

  @override
  Widget build(BuildContext context) => LavkooPress(
        onTap: () => askToDelete(context, request),
        outline: RoundOutline.all(24),
        label: getTranslated('delete', context),
        child: SizedBox.square(
          dimension: 48,
          child: Icon(Icons.delete_outline_rounded,
              size: 21, color: LavkooLook.of(context).palette.mutedText),
        ),
      );
}

/// A request the shop still looks after: what it is about, what was written, and how far it has come.
class SupportTicketWidget extends StatelessWidget {
  final SupportTicketModel supportTicketModel;
  const SupportTicketWidget({super.key, required this.supportTicketModel});

  void _askToClose(BuildContext context) {
    final support = context.read<SupportTicketController>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => LavkooConfirm(
        scene: LavkooScene.door,
        title: getTranslated('close_request_title', sheet)!,
        note: getTranslated('close_request_note', sheet),
        confirm: getTranslated('close_request', sheet)!,
        onConfirm: () {
          Navigator.of(sheet).pop();
          support.closeSupportTicket(supportTicketModel.id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final request = supportTicketModel;
    final subject = request.subject ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Slidable(
        key: ValueKey(request.id),
        endActionPane: ActionPane(
            extentRatio: .28,
            motion: const ScrollMotion(),
            children: [
              CustomSlidableAction(
                  onPressed: (_) => _askToClose(context),
                  backgroundColor: Colors.transparent,
                  foregroundColor: palette.text,
                  child: Text(getTranslated('close', context)!,
                      style: tajawalHeavy.copyWith(
                          fontSize: 15, color: palette.text))),
            ]),
        child: LavkooPane(
          kind: PaneKind.solid,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
          onTap: () => _talkAbout(request),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              LavkooStill(sceneOf(request), size: 66),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(aboutOf(context, request),
                          style: tajawalHeavy.copyWith(
                              fontSize: 15, color: look.garden.sandText)),
                      const SizedBox(height: 2),
                      Text(_momentOf(context, request),
                          style: textRegular.copyWith(
                              fontSize: 13.5, color: palette.mutedText)),
                    ]),
              ),
            ]),
            const SizedBox(height: 12),
            Text(subject,
                textDirection: directionOf(subject),
                textAlign: beginningOf(context),
                style: tajawalHeavy.copyWith(
                    fontSize: 17, height: 1.5, color: palette.text)),
            const SizedBox(height: 18),
            RequestRoad(status: request.status),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Text.rich(TextSpan(
                    text: '${getTranslated('priority', context)}: ',
                    style: textRegular.copyWith(
                        fontSize: 14, color: palette.mutedText),
                    children: [
                      TextSpan(
                          text: getTranslated(
                                  (request.priority ?? '').toLowerCase(),
                                  context) ??
                              request.priority,
                          style: textBold.copyWith(color: palette.text)),
                    ])),
              ),
              LavkooPress(
                onTap: () => _askToClose(context),
                outline: RoundOutline.all(22),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  child: Text(getTranslated('close_request', context)!,
                      style:
                          textBold.copyWith(fontSize: 14, color: palette.text)),
                ),
              ),
              _DeleteRequest(request),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// A request that is closed: one line, which still opens what was written.
class ClosedRequest extends StatelessWidget {
  const ClosedRequest(this.request, {super.key});

  final SupportTicketModel request;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final subject = request.subject ?? '';

    return LavkooPress(
      onTap: () => _talkAbout(request),
      outline: RoundOutline(look.innerCorners),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: LavkooFilled(LavkooFill.done, size: Size.square(18)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(subject,
                      textDirection: directionOf(subject),
                      textAlign: beginningOf(context),
                      style: textBold.copyWith(
                          fontSize: 15.5, height: 1.5, color: palette.text)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(
                      child: Text(aboutOf(context, request),
                          style: textRegular.copyWith(
                              fontSize: 14, color: palette.mutedText)),
                    ),
                    Text(_momentOf(context, request),
                        style: textRegular.copyWith(
                            fontSize: 13.5, color: palette.mutedText)),
                  ]),
                ]),
          ),
          _DeleteRequest(request),
        ]),
      ),
    );
  }
}
