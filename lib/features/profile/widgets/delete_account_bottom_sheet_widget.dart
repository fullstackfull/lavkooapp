import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/more/widgets/logout_confirm_bottom_sheet_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

class DeleteAccountBottomSheet extends StatelessWidget {
  final String customerId;
  const DeleteAccountBottomSheet({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) {
    final profileController = context.watch<ProfileController>();

    return LavkooConfirm(
      scene: LavkooScene.ringsApart,
      title: getTranslated('delete_account', context)!,
      note: '${getTranslated('want_to_delete_account', context)}\n\n'
          '${getTranslated('what_goes_and_what_stays_when_an_account_closes', context)}',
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
              forgetTheCustomer(context);
              RouterHelper.getLoginRoute(
                  action: RouteAction.pushNamedAndRemoveUntil);
            }
          }
        });
      },
    );
  }
}
