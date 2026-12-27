import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_celebration.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class OrderPlaceBottomSheetWidget extends StatefulWidget {
  final bool isFailed;
  final double rotateAngle;
  final IconData icon;
  final String? title;
  final String? description;
  final String? orderID;

  const OrderPlaceBottomSheetWidget({
    super.key,
    this.isFailed = false,
    this.rotateAngle = 0,
    required this.icon,
    required this.title,
    required this.description,
    this.orderID,
  });

  @override
  State<OrderPlaceBottomSheetWidget> createState() =>
      _OrderPlaceBottomSheetWidgetState();
}

class _OrderPlaceBottomSheetWidgetState
    extends State<OrderPlaceBottomSheetWidget> {
  List<int> orderIds = [];

  String orderId = '';

  @override
  void initState() {
    orderIds = convertToIntList(widget.orderID.toString());
    super.initState();
  }

  Future<void> _copy(int id) async {
    await Clipboard.setData(
        ClipboardData(text: '${getTranslated('order_id', Get.context!)}#$id'));
    if (!mounted) return;
    showCustomSnackBarWidget(getTranslated('copied', context), context,
        snackBarType: SnackBarType.success);
  }

  void _invoice(int id) {
    setState(() => orderId = '$id');
    Provider.of<OrderDetailsController>(context, listen: false)
        .getOrderInvoice('$id', context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final bool isLoggedIn =
        Provider.of<AuthController>(context, listen: false).isLoggedIn();
    final mark = Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
          color: (widget.isFailed ? palette.error : palette.success)
              .withValues(alpha: .12),
          shape: BoxShape.circle),
      child: Icon(widget.isFailed ? Icons.close_rounded : widget.icon,
          size: 38, color: widget.isFailed ? palette.error : palette.success),
    );

    return LavkooSheet(
      action: CustomButton(
          buttonText: getTranslated('explore_more_items', context),
          onTap: () => RouterHelper.getDashboardRoute(
              action: RouteAction.pushReplacement, page: 'home')),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: palette.mutedText)),
          ),
          Center(
              child: widget.isFailed ? mark : LavkooCelebration(child: mark)),
          const SizedBox(height: 18),
          Text(widget.title!,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 22, height: 1.35, color: palette.text)),
          const SizedBox(height: 8),
          Text(
              getTranslated(
                  isLoggedIn
                      ? 'your_order_placed'
                      : 'your_order_placed_and_it_will_process',
                  context)!,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.7, color: palette.mutedText)),
          if (!isLoggedIn)
            Text(getTranslated('you_can_use_this_id_to_track', context)!,
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.7, color: palette.mutedText)),
          const SizedBox(height: 18),
          for (final id in orderIds)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
              decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: LavkooLook.of(context).innerCorners),
              child: Row(children: [
                Expanded(
                  child: Text('${getTranslated('order_id', context)} #$id',
                      style:
                          textBold.copyWith(fontSize: 15, color: palette.text)),
                ),
                IconButton(
                    tooltip: getTranslated('copy', context),
                    onPressed: () => _copy(id),
                    icon: Icon(Icons.copy_rounded,
                        size: 20, color: palette.primary)),
                if (!isLoggedIn)
                  Consumer<OrderDetailsController>(
                      builder: (context, details, _) =>
                          details.isInvoiceLoading && orderId == '$id'
                              ? SizedBox.square(
                                  dimension: 48,
                                  child: Center(
                                    child: SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.primary)),
                                  ),
                                )
                              : IconButton(
                                  tooltip: getTranslated(
                                      'download_invoice_title', context),
                                  onPressed: () => _invoice(id),
                                  icon: Icon(Icons.download_rounded,
                                      size: 22, color: palette.primary))),
              ]),
            ),
        ]),
      ),
    );
  }

  List<int> convertToIntList(String input) {
    if (input.trim().isEmpty) return [];

    return input
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map(int.parse)
        .toList();
  }
}
