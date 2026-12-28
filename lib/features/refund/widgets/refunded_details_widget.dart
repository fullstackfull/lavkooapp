import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_result_model.dart';
import 'package:syriapharmacy/features/refund/widgets/change_log_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_stamp.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_thing.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What became of a request to give a thing back: its paper with the shop's stamp on it, and what was said on both sides.
class RefundDetailsWidget extends StatefulWidget {
  final OrderDetailsModel line;
  const RefundDetailsWidget({super.key, required this.line});
  @override
  RefundDetailsWidgetState createState() => RefundDetailsWidgetState();
}

class RefundDetailsWidgetState extends State<RefundDetailsWidget> {
  @override
  void initState() {
    super.initState();
    _ask();
  }

  void _ask() => Provider.of<RefundController>(context, listen: false)
      .getRefundResult(context, widget.line.id);

  @override
  Widget build(BuildContext context) {
    final refunds = context.watch<RefundController>();
    final asked = refunds.refundResultModel?.refundRequest?.firstOrNull;

    return LavkooPage(
      title: getTranslated('refund_request_details', context)!,
      subtitle:
          '${getTranslated('order_id_refund_details', context)} #${widget.line.orderId}',
      slivers: [
        if (asked == null && refunds.isLoading)
          const SliverToBoxAdapter(child: _WhileItIsAsked())
        else if (asked == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
              scene: LavkooScene.searchNone,
              title: getTranslated('request_cannot_be_shown', context)!,
              action: CustomButton(
                  buttonText: getTranslated('retry', context),
                  onTap: () => setState(_ask)),
            ),
          )
        else
          SliverList.list(children: [
            _Paper(line: widget.line, asked: asked),
            _Reason(asked),
            if (asked.refundStatus?.isNotEmpty ?? false)
              const ChangeLogWidget(),
          ]),
      ],
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.line, required this.asked});

  final OrderDetailsModel line;
  final RefundRequest asked;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final amount =
        context.watch<RefundController>().refundInfoModel?.refund?.refundAmount;

    return LavkooPane(
      kind: PaneKind.solid,
      outline: const ReceiptOutline(),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 26),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        RefundedThing(line),
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 14), child: LavkooDots()),
        Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(getTranslated('refundable_amount', context)!,
                    style: textRegular.copyWith(
                        fontSize: 14, color: palette.mutedText)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: LavkooMoney(
                      PriceConverter.convertOrderPrice(
                          context, amount ?? asked.amount,
                          market: line.order?.market),
                      size: 34),
                ),
                const SizedBox(height: 8),
                for (final (name, day) in [
                  ('order_date', line.createdAt),
                  ('request_date', asked.createdAt),
                ])
                  if (DateTime.tryParse(day ?? '') case final date?)
                    Text(
                        '${getTranslated(name, context)}: ${DateConverter.dayOf(date)}',
                        style: textRegular.copyWith(
                            fontSize: 14,
                            height: 1.6,
                            color: palette.mutedText)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          RefundStamp('${asked.status}'),
        ]),
      ]),
    );
  }
}

/// Why the customer gives it back, in their own words and pictures.
class _Reason extends StatelessWidget {
  const _Reason(this.asked);

  final RefundRequest asked;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final pictures = [
      for (final picture in asked.imagesFullUrl ?? const <ImageFullUrl>[])
        if (picture.path case final path?) path
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LavkooHeading(getTranslated('request_reason_refund_details', context)!),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${asked.refundReason}',
              style: textRegular.copyWith(
                  fontSize: 16, height: 1.65, color: look.palette.text)),
          if (pictures.isNotEmpty) ...[
            const SizedBox(height: 14),
            LavkooPictures(children: [
              for (final (index, picture) in pictures.indexed)
                LavkooPress(
                  outline: const NicheOutline(),
                  label: getTranslated('picture_of_pictures', context)!
                      .replaceAll('{number}', '${index + 1}')
                      .replaceAll('{count}', '${pictures.length}'),
                  onTap: () => showDialog(
                      context: context,
                      builder: (_) => ImageDialog(imageUrl: picture)),
                  child: LavkooWindow(
                    outline: const NicheOutline(),
                    child: CustomImageWidget(
                        image: picture,
                        width: LavkooPictures.window.width,
                        height: LavkooPictures.window.height,
                        fit: BoxFit.cover),
                  ),
                ),
            ]),
          ],
        ]),
      ),
    ]);
  }
}

class _WhileItIsAsked extends StatelessWidget {
  const _WhileItIsAsked();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const LavkooBone(height: 300, outline: ReceiptOutline()),
            const SizedBox(height: 26),
            LavkooBone.line(20, share: .4),
            const SizedBox(height: 14),
            LavkooBone.line(15),
            const SizedBox(height: 8),
            LavkooBone.line(15, share: .7),
          ]),
        ),
      );
}
