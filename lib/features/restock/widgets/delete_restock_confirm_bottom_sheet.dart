import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class DeleteRestockCustomBottomSheetWidget extends StatelessWidget {
  const DeleteRestockCustomBottomSheetWidget({super.key});

  void _confirm(BuildContext context) {
    showDialog(context: context, builder: (ctx) => const CustomLoaderWidget());
    Provider.of<RestockController>(context, listen: false)
        .deleteRestockProduct(null, 'all', null);
    Navigator.of(context).pop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: const CustomAssetImageWidget(Images.delete),
      title: getTranslated('are_you_sure', context)!,
      note: getTranslated('want_to_remove_all_restock', context),
      confirm: getTranslated('delete', context)!,
      isDanger: true,
      onConfirm: () => _confirm(context),
    );
  }
}
