import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/widgets/bells_on_a_stage.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Shows them under their glasses and asks once more before the customer is told of none of the products any longer. It stays, with its button at work, until the shop has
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

  /// As they were asked about: the list is empty as soon as the shop has said yes.
  late final List<AwaitedProduct> _awaited = [
    for (final one
        in context.read<RestockController>().restockProductModel?.data ??
            const <AwaitedProduct>[])
      if (one.product != null) one
  ];

  Future<void> _forgetAll() async {
    setState(() => _isWorking = true);
    await context.read<RestockController>().forgetAll();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.read<RestockController>().restockProductModel;

    return LavkooSheet(
      title: getTranslated('stop_waiting_for_all_asked', context)!,
      note: getTranslated('stop_waiting_for_all_note', context),
      action: WaitOrNot(
          end: getTranslated('stop_waiting_for_all', context)!,
          keep: 'go_on_waiting_for_all',
          isWorking: _isWorking,
          onEnd: _forgetAll),
      child: BellsOnAStage(_awaited,
          count: model?.totalSize ?? _awaited.length, isLit: !_isWorking),
    );
  }
}
