import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/models/support_ticket_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';

class SupportTicketWidget extends StatelessWidget {
  final SupportTicketModel supportTicketModel;
  final int index;
  const SupportTicketWidget({super.key, required this.supportTicketModel, required this.index});

  @override
  Widget build(BuildContext context) {
    final support = context.watch<SupportTicketController>();
    final palette = LavkooLook.of(context).palette;
    final ticket = supportTicketModel;
    final isClosed = ticket.status == 'close';

    void close() =>
        context.read<SupportTicketController>().closeSupportTicket(ticket.id);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_willShowDate(index, support.supportTicketList))
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Text(
              DateConverter.getRelativeDateStatus(
                  support.supportTicketList?[index].createdAt ?? '', context),
              style: textBold.copyWith(
                  fontSize: 14, color: palette.mutedText)),
        ),
      Slidable(
        key: ValueKey(ticket.id ?? index),
        enabled: !isClosed,
        endActionPane: ActionPane(
            extentRatio: .28,
            motion: const ScrollMotion(),
            children: [
              SlidableAction(
                  onPressed: (_) => close(),
                  backgroundColor: palette.background,
                  foregroundColor: palette.error,
                  icon: Icons.close_rounded,
                  label: getTranslated('close', context)),
            ]),
        child: LavkooPanel(
          onTap: () => RouterHelper.getSupportConversationRoute(
              action: RouteAction.push, supportTicketModel: ticket),
          padding: EdgeInsetsDirectional.fromSTEB(16, 16, 16, isClosed ? 16 : 6),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Text(ticket.subject ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                            fontSize: 16, height: 1.45, color: palette.text)),
                  ),
                  const SizedBox(width: 10),
                  LavkooStatus(
                      getTranslated(
                          switch (ticket.status) {
                            'pending' => 'pending',
                            'open' => 'open',
                            _ => 'closed',
                          },
                          context)!,
                      tone: switch (ticket.status) {
                        'pending' => LavkooTone.waiting,
                        'open' => LavkooTone.good,
                        _ => LavkooTone.calm,
                      }),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  SizedBox.square(
                    dimension: 18,
                    child: CustomAssetImageWidget(
                        switch (ticket.type?.toLowerCase()) {
                      'website problem' => Images.websiteProblem,
                      'complaint' => Images.complaint,
                      'partner request' => Images.partnerRequest,
                      _ => Images.infoQuery,
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        getTranslated(
                                _toSnakeCase(ticket.type ?? ''), context) ??
                            '${ticket.type}',
                        style: textMedium.copyWith(
                            fontSize: 13.5, color: palette.mutedText)),
                  ),
                  Text(
                      DateConverter.getLocalTimeWithAMPM(
                          ticket.createdAt ?? ''),
                      style: textRegular.copyWith(
                          fontSize: 13, color: palette.mutedText)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Text.rich(
                        TextSpan(
                            text: '${getTranslated('priority', context)}  ',
                            children: [
                              TextSpan(
                                  text: getTranslated(
                                          _toSnakeCase(ticket.priority ?? ''),
                                          context) ??
                                      ticket.priority?.capitalize(),
                                  style: textBold.copyWith(
                                      color: switch (
                                          ticket.priority?.toLowerCase()) {
                                    'urgent' => palette.error,
                                    'high' => palette.warning,
                                    _ => palette.text,
                                  })),
                            ]),
                        style: textRegular.copyWith(
                            fontSize: 13.5, color: palette.mutedText)),
                  ),
                  if (!isClosed)
                    TextButton(
                        onPressed: close,
                        style: TextButton.styleFrom(
                            foregroundColor: palette.error,
                            minimumSize: const Size(48, 44)),
                        child: Text(getTranslated('close', context)!,
                            style: textBold.copyWith(fontSize: 13.5))),
                ]),
              ]),
        ),
      ),
    ]);
  }

  String _toSnakeCase(String input) {
    return input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
  }


  bool _willShowDate(int index, List<SupportTicketModel>? supportTicketList) {

    if (supportTicketList?.isEmpty ?? true) return false;
    if (index == 0) return true;


    final currentSupportTicket = supportTicketList?[index];
    final currentSupportTicketDate = DateTime.tryParse(currentSupportTicket?.createdAt ?? '');


    final previousSupportTicket = supportTicketList?[index - 1];
    final previousSupportTicketDate = DateTime.tryParse(previousSupportTicket?.createdAt ?? '');

    return currentSupportTicketDate?.day != previousSupportTicketDate?.day;
  }

}
