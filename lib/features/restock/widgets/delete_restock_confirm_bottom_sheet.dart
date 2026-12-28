import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Asks once more before the customer is told of none of the products any longer. It stays, with its button at work, until the shop has
/// answered.
class DeleteRestockCustomBottomSheetWidget extends StatefulWidget {
  const DeleteRestockCustomBottomSheetWidget({super.key});

  @override
  State<DeleteRestockCustomBottomSheetWidget> createState() =>
      _DeleteRestockCustomBottomSheetWidgetState();
}

class _DeleteRestockCustomBottomSheetWidgetState
    extends State<DeleteRestockCustomBottomSheetWidget> {
  bool _isWorking = false;

  Future<void> _forgetAll() async {
    setState(() => _isWorking = true);
    await context.read<RestockController>().forgetAll();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        scene: LavkooScene.bell,
        title: getTranslated('stop_waiting_for_all_asked', context)!,
        note: getTranslated('stop_waiting_for_all_note', context),
        cancel: getTranslated('go_on_waiting', context),
        confirm: getTranslated('stop_waiting_for_all', context)!,
        isWorking: _isWorking,
        onConfirm: _forgetAll,
      );
}
