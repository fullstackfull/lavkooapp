import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_result_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What was said to a request to give a thing back: each word on it, who said it, when and why.
class ChangeLogWidget extends StatelessWidget {
  const ChangeLogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final asked = context
        .watch<RefundController>()
        .refundResultModel
        ?.refundRequest
        ?.firstOrNull;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('refund_request_status', context)!),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: LavkooSteps(steps: [
          for (final change in asked?.refundStatus ?? const <RefundStatus>[])
            _said(context, change),
        ]),
      ),
    ]);
  }

  LavkooStep _said(BuildContext context, RefundStatus change) {
    final palette = LavkooLook.of(context).palette;
    final status = change.status?.toLowerCase();
    final by = change.changeBy ?? '';
    final reason = change.message?.trim() ?? '';
    final moment = DateTime.tryParse(change.createdAt ?? '');

    return LavkooStep(
      title: getTranslated(status, context) ?? '$status',
      isDone: true,
      hasFailed: status == 'rejected',
      note: moment == null ? null : DateConverter.shortMomentOf(moment),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (by.isNotEmpty)
          Text(
              '${getTranslated('updated_by', context)}: ${getTranslated(by == 'admin' ? 'shop' : by, context) ?? by}',
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.6, color: palette.mutedText)),
        if (reason.isNotEmpty)
          Text(reason,
              semanticsLabel: '${getTranslated('reason', context)}: $reason',
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.6, color: palette.text)),
      ]),
    );
  }
}
