import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/how_to_use_dialog_widget.dart';
import 'package:provider/provider.dart';

class LoyaltyPointConverterDialogueWidget extends StatefulWidget {
  final double? myPoint;
  const LoyaltyPointConverterDialogueWidget({super.key, this.myPoint});
  @override
  State<LoyaltyPointConverterDialogueWidget> createState() =>
      _LoyaltyPointConverterDialogueWidgetState();
}

class _LoyaltyPointConverterDialogueWidgetState
    extends State<LoyaltyPointConverterDialogueWidget> {
  double convertPointAmount = 0;
  final TextEditingController _convertPointAmountController =
      TextEditingController();

  @override
  void dispose() {
    _convertPointAmountController.dispose();
    super.dispose();
  }

  void _convert(LoyaltyPointController convert, int? min) {
    final point = int.tryParse(_convertPointAmountController.text.trim()) ?? 0;
    if (point <= 0) {
      Navigator.pop(context);
      showCustomSnackBarWidget(
          getTranslated('point_must_be_positive', context), context,
          snackBarType: SnackBarType.warning);
    } else if (point < min!) {
      Navigator.pop(context);
      showCustomSnackBarWidget(
          '${getTranslated('minimum_point_is', context)} $min', context,
          snackBarType: SnackBarType.warning);
    } else if (point.toDouble() > widget.myPoint!) {
      Navigator.pop(context);
      showCustomSnackBarWidget(
          getTranslated('insufficient_point', context), context,
          snackBarType: SnackBarType.warning);
    } else {
      convert.convertPointToCurrency(context, point).then((value) {
        if (mounted) {
          Navigator.pop(context);
          Provider.of<ProfileController>(context, listen: false)
              .getUserInfo(context);
          convert.getLoyaltyPointList(context, 1);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = context.read<SplashController>().configModel!;
    final double? exchangeRate = config.loyaltyPointExchangeRate;
    final int? min = config.loyaltyPointMinimumPoint;
    final convert = context.watch<LoyaltyPointController>();
    final palette = LavkooLook.of(context).palette;

    return LavkooSheet(
      title: getTranslated('convert_point_to_wallet_money', context),
      note: getTranslated('enter_point_amount', context),
      action: CustomButton(
          isLoading: convert.isConvert,
          buttonText: getTranslated('convert_to_currency', context),
          onTap: convert.isConvert ? null : () => _convert(convert, min)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CustomTextFieldWidget(
            controller: _convertPointAmountController,
            hintText: '0',
            textAlign: TextAlign.center,
            showLabelText: false,
            inputType: TextInputType.number,
            onChanged: (value) => setState(() => convertPointAmount =
                PriceConverter.worthOfPoints(
                    context, double.tryParse(value) ?? 0,
                    pointsPerUnit: exchangeRate)),
          ),
          const SizedBox(height: 12),
          Text(
              '${getTranslated('converted_amount', context)} = ${PriceConverter.getUnitCurrency(context, convertPointAmount)}',
              textAlign: TextAlign.center,
              style: tajawalHeavy.copyWith(fontSize: 17, color: palette.text)),
          const SizedBox(height: 18),
          for (final note in [
            '${getTranslated('minimum_exchange_point_is', context)} $min',
            getTranslated('note_point_one', context)!,
            '${NumberFormat('0.##', 'en').format(exchangeRate ?? 0)} ${getTranslated('note_point_two', context)} '
                '${PriceConverter.getUnitCurrency(context, PriceConverter.worthOfPoints(context, exchangeRate ?? 0, pointsPerUnit: exchangeRate))}',
            getTranslated('note_point_three', context)!,
            getTranslated('note_point_four', context)!,
          ])
            PointWithTextWidget(text: note),
        ]),
      ),
    );
  }
}
