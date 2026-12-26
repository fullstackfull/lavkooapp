import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class DeleteAccountBottomSheet extends StatelessWidget {
  final String customerId;
  const DeleteAccountBottomSheet({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) {
    final profileController = context.watch<ProfileController>();

    return LavkooConfirm(
      picture: const CustomAssetImageWidget(Images.delete),
      title: getTranslated('delete_account', context)!,
      note: getTranslated('want_to_delete_account', context),
      confirm: getTranslated('delete', context)!,
      isDanger: true,
      isWorking: profileController.isDeleting,
      onConfirm: () {
        profileController
            .deleteCustomerAccount(context, int.parse(customerId))
            .then((condition) {
          if (context.mounted) {
            Navigator.pop(context);
            if (condition.response?.statusCode == 200) {
              Navigator.pop(context);
              Provider.of<AuthController>(context, listen: false)
                  .clearSharedData();
              RouterHelper.getLoginRoute(
                  action: RouteAction.pushNamedAndRemoveUntil);
            }
          }
        });
      },
    );
  }
}
