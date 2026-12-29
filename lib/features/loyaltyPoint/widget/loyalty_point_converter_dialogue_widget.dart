import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Points above, money below, and between them the way from the one to the other: what is written above is worth at once what stands below.
class LoyaltyPointConverterDialogueWidget extends StatefulWidget {
  const LoyaltyPointConverterDialogueWidget({super.key, this.myPoint});

  final double? myPoint;

  @override
  State<LoyaltyPointConverterDialogueWidget> createState() =>
      _LoyaltyPointConverterDialogueWidgetState();
}

class _LoyaltyPointConverterDialogueWidgetState
    extends State<LoyaltyPointConverterDialogueWidget> {
  final TextEditingController _convertPointAmountController =
      TextEditingController();
  String? _fault;
  int _refusals = 0;

  @override
  void dispose() {
    _convertPointAmountController.dispose();
    super.dispose();
  }

  String? _faultOf(int point, int? least) => switch (point) {
        <= 0 => getTranslated('point_must_be_positive', context),
        _ when point < (least ?? 0) =>
          '${getTranslated('minimum_point_is', context)} $least',
        _ when point > (widget.myPoint ?? 0) =>
          getTranslated('insufficient_point', context),
        _ => null,
      };

  Future<void> _convert(int? least) async {
    final point = int.tryParse(_convertPointAmountController.text.trim()) ?? 0;
    final fault = _faultOf(point, least);
    if (fault != null) return _refuse(fault);

    final loyalty = context.read<LoyaltyPointController>();
    final profile = context.read<ProfileController>();
    final navigator = Navigator.of(context);
    final isDone = await loyalty.convertPointToCurrency(context, point);
    if (!mounted) return;
    if (!isDone) {
      return _refuse(getTranslated('point_converted_failed', context)!);
    }
    profile.getUserInfo(context);
    loyalty.getLoyaltyPointList(context, 1);
    navigator.pop();
  }

  void _refuse(String fault) => setState(() {
        _fault = fault;
        _refusals++;
      });

  void _takeAll() {
    _convertPointAmountController.text =
        (widget.myPoint ?? 0).toStringAsFixed(0);
    setState(() => _fault = null);
  }

  @override
  Widget build(BuildContext context) {
    final config = context.read<SplashController>().configModel!;
    final rate = config.loyaltyPointExchangeRate;
    final least = config.loyaltyPointMinimumPoint;
    final loyalty = context.watch<LoyaltyPointController>();
    final look = LavkooLook.of(context);
    String worthOf(double points) => PriceConverter.getUnitCurrency(context,
        PriceConverter.worthOfPoints(context, points, pointsPerUnit: rate));

    return LavkooSheet(
      title: getTranslated('convert_point_to_wallet_money', context),
      trailing: LavkooRoundButton(
          icon: Icons.close_rounded,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onTap: () => Navigator.of(context).pop()),
      action: CustomButton(
          isLoading: loyalty.isConvert,
          buttonText: getTranslated('convert_to_currency', context),
          onTap: loyalty.isConvert ? null : () => _convert(least)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooShake(
            refusals: _refusals,
            child: Stack(alignment: Alignment.center, children: [
              Column(children: [
                _Points(
                  controller: _convertPointAmountController,
                  mine: widget.myPoint ?? 0,
                  fault: _fault,
                  onChanged: () => setState(() => _fault = null),
                  onTakeAll: _takeAll,
                ),
                const SizedBox(height: 8),
                _Money(worthOf(double.tryParse(
                        _convertPointAmountController.text.trim()) ??
                    0)),
              ]),
              Positioned(
                bottom: _Money.height - 22,
                child: const LavkooRoundPlate(
                    isLit: true, child: Icon(Icons.south_rounded, size: 21)),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          for (final note in [
            '${getTranslated('minimum_exchange_point_is', context)} $least',
            '${NumberFormat('0.##', 'en').format(rate ?? 0)} ${getTranslated('note_point_two', context)} '
                '${inOnePiece(worthOf(rate ?? 0))}',
            getTranslated('note_point_one', context)!,
            getTranslated('note_point_three', context)!,
          ])
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Text(note,
                  style: textRegular.copyWith(
                      fontSize: 14,
                      height: 1.55,
                      color: look.palette.mutedText)),
            ),
        ]),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({
    required this.controller,
    required this.mine,
    required this.fault,
    required this.onChanged,
    required this.onTakeAll,
  });

  final TextEditingController controller;
  final double mine;
  final String? fault;
  final VoidCallback onChanged;
  final VoidCallback onTakeAll;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final all = mine.toStringAsFixed(0);

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.cardCorners),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(getTranslated('enter_point_amount', context)!,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.4, color: look.palette.text)),
          ),
          LavkooChip('${getTranslated('all', context)} \u2066$all\u2069',
              isOn: controller.text == all, onTap: onTakeAll),
        ]),
        TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: look.figure(56, color: look.palette.text),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            hintText: '0',
            hintStyle: look.figure(56, color: look.garden.secondInk),
          ),
        ),
        if (fault case final fault?)
          Text(fault,
              textAlign: TextAlign.center,
              style: textBold.copyWith(
                  fontSize: 14, height: 1.5, color: look.palette.error)),
      ]),
    );
  }
}

class _Money extends StatelessWidget {
  const _Money(this.worth);

  final String worth;

  static const double height = 112;

  @override
  Widget build(BuildContext context) {
    final ink = LavkooLook.of(context).garden.lampCardInk;

    return SizedBox(
      height: height,
      child: LavkooPane(
        kind: PaneKind.lamp,
        padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
        child: Column(children: [
          Text(getTranslated('converted_amount', context)!,
              style: textBold.copyWith(fontSize: 14, height: 1.4, color: ink)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: LavkooMoney(worth, size: 38, color: ink, smallColor: ink),
            ),
          ),
        ]),
      ),
    );
  }
}
