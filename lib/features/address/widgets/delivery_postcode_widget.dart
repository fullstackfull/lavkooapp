import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A part of an address that is chosen and not written, under its name.
class AddressFrame extends StatelessWidget {
  final String label;
  final Widget child;
  const AddressFrame({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(getTranslated(label, context)!,
          style: textMedium.copyWith(fontSize: 13, color: palette.mutedText)),
      const SizedBox(height: 6),
      Container(
        constraints: const BoxConstraints(minHeight: 52),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
            borderRadius: look.innerCorners,
            color: palette.surface,
            border: Border.all(color: palette.border)),
        child: child,
      ),
    ]);
  }
}

/// The postcodes the shop delivers to; it keeps no address outside them.
class DeliveryPostcodeWidget extends StatelessWidget {
  final TextEditingController postcode;
  const DeliveryPostcodeWidget({super.key, required this.postcode});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final written = textMedium.copyWith(fontSize: 15, color: palette.text);
    final postcodes = {
      for (final area in context.watch<AddressController>().restrictedZipList)
        if (area.zipcode case final code?) code
    };

    return AddressFrame(
      label: 'zip_code',
      child: DropdownButtonFormField<String>(
        key: ValueKey(postcodes.length),
        isExpanded: true,
        dropdownColor: palette.surface,
        borderRadius: look.innerCorners,
        decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 8)),
        icon: Icon(Icons.keyboard_arrow_down_rounded, color: palette.mutedText),
        initialValue: postcodes.contains(postcode.text) ? postcode.text : null,
        items: [
          for (final code in postcodes)
            DropdownMenuItem(value: code, child: Text(code, style: written)),
        ],
        onChanged: (value) => postcode.text = value!,
        validator: (value) => value == null
            ? getTranslated('zip_code_is_required', context)
            : null,
      ),
    );
  }
}
