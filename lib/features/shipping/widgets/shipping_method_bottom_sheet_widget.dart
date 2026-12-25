import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';

class ShippingMethodBottomSheetWidget extends StatefulWidget {
  final String? groupId;
  final int? sellerId;
  final int sellerIndex;
  const ShippingMethodBottomSheetWidget(
      {super.key,
      required this.groupId,
      required this.sellerId,
      required this.sellerIndex});

  @override
  ShippingMethodBottomSheetWidgetState createState() =>
      ShippingMethodBottomSheetWidgetState();
}

class ShippingMethodBottomSheetWidgetState
    extends State<ShippingMethodBottomSheetWidget> {
  int selectedIndex = 0;
  @override
  void initState() {
    if (Provider.of<ShippingController>(context, listen: false).shippingList !=
            null &&
        Provider.of<ShippingController>(context, listen: false)
            .shippingList!
            .isNotEmpty) {
      selectedIndex = Provider.of<ShippingController>(context, listen: false)
              .shippingList![widget.sellerIndex]
              .shippingIndex ??
          0;
    }
    super.initState();
  }

  void _take(ShippingController shipping) {
    if (selectedIndex < 0) {
      showCustomSnackBarWidget(
          getTranslated('select_shipping_method', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    shipping.setSelectedShippingMethod(selectedIndex, widget.sellerIndex);
    if (shipping.isLoading) return;
    shipping.addShippingMethod(
        context,
        shipping.shippingList![widget.sellerIndex]
            .shippingMethodList![selectedIndex].id,
        widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final shipping = context.watch<ShippingController>();
    final palette = LavkooLook.of(context).palette;
    final ways = (shipping.shippingList?.isNotEmpty ?? false)
        ? shipping.shippingList![widget.sellerIndex].shippingMethodList
        : null;
    final isWaiting = shipping.isLoading || ways == null;

    return LavkooSheet(
      title: getTranslated('select_shipping_method', context),
      note: getTranslated('choose_a_method_for_your_delivery', context),
      trailing: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.close_rounded, color: palette.mutedText)),
      action: isWaiting || ways.isEmpty
          ? null
          : CustomButton(
              buttonText: getTranslated('select', context),
              onTap: () => _take(shipping)),
      child: isWaiting
          ? const LavkooSkeleton(count: 2, height: 64)
          : ways.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                      getTranslated('no_shipping_method_available', context)!,
                      textAlign: TextAlign.center,
                      style: textRegular.copyWith(
                          fontSize: 14, color: palette.mutedText)),
                )
              : Column(children: [
                  for (final (index, way) in ways.indexed)
                    LavkooChoice(
                      title: way.title ?? '',
                      subtitle:
                          '${getTranslated('shipping_time', context)}: ${way.duration}',
                      isChosen: selectedIndex == index,
                      onTap: () => setState(() => selectedIndex = index),
                      trailing: Text(
                          PriceConverter.convertPrice(context, way.cost),
                          style: tajawalHeavy.copyWith(
                              fontSize: 15.5, color: palette.text)),
                    ),
                ]),
    );
  }
}
