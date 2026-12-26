import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/widgets/change_log_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:provider/provider.dart';

class RefundDetailsWidget extends StatefulWidget {
  final Product? product;
  final int? orderDetailsId;
  final String? createdAt;
  final OrderDetailsModel? orderDetailsModel;
  const RefundDetailsWidget(
      {super.key,
      required this.product,
      required this.orderDetailsId,
      this.orderDetailsModel,
      required this.createdAt});
  @override
  RefundDetailsWidgetState createState() => RefundDetailsWidgetState();
}

class RefundDetailsWidgetState extends State<RefundDetailsWidget> {
  @override
  void initState() {
    Provider.of<RefundController>(context, listen: false)
        .getRefundResult(context, widget.orderDetailsId);
    super.initState();
  }

  static LavkooTone _toneOf(String? status) => switch (status) {
        'rejected' => LavkooTone.bad,
        'pending' => LavkooTone.waiting,
        _ => LavkooTone.good,
      };

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final refund = context.watch<RefundController>();
    final asked = refund.refundResultModel?.refundRequest?.firstOrNull;
    final pictures = asked?.images ?? const [];

    return LavkooPage(
      title: getTranslated('refund_request_details', context)!,
      subtitle:
          '${getTranslated('order_id_refund_details', context)} #${widget.orderDetailsModel?.orderId}',
      slivers: [
        if (asked == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 3, height: 120))
        else
          SliverList.list(children: [
            LavkooPanel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LavkooStatus(
                        '${getTranslated('${asked.status}', context)}'
                            .toCapitalized(),
                        tone: _toneOf(asked.status)),
                    const SizedBox(height: 14),
                    Text('${getTranslated('refundable_amount', context)}',
                        style: textRegular.copyWith(
                            fontSize: 13, color: palette.mutedText)),
                    Text(
                        PriceConverter.convertPrice(context,
                            refund.refundInfoModel!.refund!.refundAmount),
                        style: tajawalBlack.copyWith(
                            fontSize: 26, height: 1.4, color: palette.text)),
                    const SizedBox(height: 10),
                    LavkooFact(
                        '${getTranslated('order_date', context)}',
                        DateConverter.refundDateTime(
                            widget.orderDetailsModel!.createdAt!)),
                    LavkooFact('${getTranslated('request_date', context)}',
                        DateConverter.refundDateTime(asked.createdAt!)),
                  ]),
            ),
            LavkooPanel(
              title:
                  '${getTranslated('request_reason_refund_details', context)}',
              icon: Icons.edit_note_rounded,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${asked.refundReason}',
                        style: textRegular.copyWith(
                            fontSize: 15,
                            height: 1.7,
                            color: palette.mutedText)),
                    if (pictures.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      LavkooPictures(children: [
                        for (final (index, picture) in pictures.indexed)
                          InkWell(
                            onTap: () => showDialog(
                                context: context,
                                builder: (_) => ImageDialog(
                                    imageUrl:
                                        '${AppConstants.baseUrl}/storage/app/public/refund/'
                                        '$picture')),
                            child: ClipRRect(
                              borderRadius: look.innerCorners,
                              child: CustomImageWidget(
                                  image: '${asked.imagesFullUrl![index].path}',
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover),
                            ),
                          ),
                      ]),
                    ],
                  ]),
            ),
            if (asked.refundStatus?.isNotEmpty ?? false)
              const ChangeLogWidget(),
          ]),
      ],
    );
  }
}
