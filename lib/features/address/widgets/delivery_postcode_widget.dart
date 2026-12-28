import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_chosen_field.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The postcodes the shop delivers to; it keeps no address outside them.
class DeliveryPostcodeWidget extends StatelessWidget {
  final TextEditingController postcode;
  const DeliveryPostcodeWidget({super.key, required this.postcode});

  @override
  Widget build(BuildContext context) {
    final postcodes = {
      for (final area in context.watch<AddressController>().restrictedZipList)
        if (area.zipcode case final code?) code
    }.toList();

    return ListenableBuilder(
      listenable: postcode,
      builder: (context, _) => LavkooChosenField<String>(
        label: getTranslated('zip_code', context)!,
        icon: Icons.markunread_mailbox_outlined,
        isRequired: true,
        choices: postcodes,
        chosen: postcodes.contains(postcode.text) ? postcode.text : null,
        nameOf: (code) => code,
        whenMissing: getTranslated('zip_code_is_required', context),
        onChoose: (code) => postcode.text = code,
      ),
    );
  }
}
