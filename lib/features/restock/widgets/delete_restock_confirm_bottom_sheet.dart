import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Asked before the customer waits for none of the products any more.
class DeleteRestockCustomBottomSheetWidget extends StatefulWidget {
  const DeleteRestockCustomBottomSheetWidget({super.key});

  @override
  State<DeleteRestockCustomBottomSheetWidget> createState() =>
      _DeleteRestockCustomBottomSheetWidgetState();
}

class _DeleteRestockCustomBottomSheetWidgetState
    extends State<DeleteRestockCustomBottomSheetWidget> {
  bool _isGoing = false;

  Future<void> _waitForNone() async {
    setState(() => _isGoing = true);
    await context
        .read<RestockController>()
        .deleteRestockProduct(null, 'all', null);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        scene: LavkooScene.bell,
        title: getTranslated('are_you_sure', context)!,
        note: getTranslated('want_to_remove_all_restock', context),
        confirm: getTranslated('clear_all', context)!,
        isDanger: true,
        isWorking: _isGoing,
        onConfirm: _waitForNone,
      );
}
