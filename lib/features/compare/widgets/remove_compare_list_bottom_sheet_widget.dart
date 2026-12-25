import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class RemoveFromCompareListBottomSheet extends StatelessWidget {
  const RemoveFromCompareListBottomSheet({super.key});

  void _confirm(BuildContext context) {
    Provider.of<CompareController>(context, listen: false)
        .removeAllCompareList();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: Image.asset(Images.compare),
      title: getTranslated('remove_from_compare_list', context)!,
      note: getTranslated('remove_all_compare', context),
      confirm: getTranslated('remove', context)!,
      isDanger: true,
      onConfirm: () => _confirm(context),
    );
  }
}
