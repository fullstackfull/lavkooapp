import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class RemoveFromAddressBottomSheet extends StatelessWidget {
  final int addressId;
  final int index;
  const RemoveFromAddressBottomSheet(
      {super.key, required this.addressId, required this.index});

  void _confirm(BuildContext context) {
    Provider.of<AddressController>(context, listen: false)
        .deleteAddress(addressId);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: Image.asset(Images.removeAddress),
      title: getTranslated('remove_this_address', context)!,
      note: getTranslated('address_will_remove', context),
      confirm: getTranslated('remove', context)!,
      isDanger: true,
      onConfirm: () => _confirm(context),
    );
  }
}
