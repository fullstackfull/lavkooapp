import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/checkout/widgets/create_account_widget.dart';
import 'package:provider/provider.dart';

/// Where the order goes, and an account for a guest who wants one with it. The bill goes where the parcel goes; the customer is not
/// asked for a second address.
class ShippingDetailsWidget extends StatelessWidget {
  final bool hasPhysical;
  final bool billingAddress;
  final GlobalKey<FormState> passwordFormKey;

  const ShippingDetailsWidget({
    super.key,
    required this.hasPhysical,
    required this.billingAddress,
    required this.passwordFormKey,
  });

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final bool isGuest =
        !Provider.of<AuthController>(context, listen: false).isLoggedIn();

    return Consumer2<CheckoutController, AddressController>(
        builder: (context, checkout, addresses, _) {
      final isForTheBill = !hasPhysical && billingAddress;
      final at =
          isForTheBill ? checkout.addressOfTheBill : checkout.addressIndex;
      final list = addresses.addressList ?? const <AddressModel>[];
      final address =
          at != null && at >= 0 && at < list.length ? list[at] : null;
      void choose() => isForTheBill
          ? RouterHelper.getSavedBillingAddressListRoute(fromGuest: isGuest)
          : RouterHelper.getSavedAddressListRoute(fromGuest: isGuest);

      return Column(children: [
        if (hasPhysical || isForTheBill)
          LavkooPanel(
            title: getTranslated(
                isForTheBill ? 'billing_address' : 'delivery_to', context),
            padding: EdgeInsets.zero,
            child: address == null
                ? LavkooRow(
                    icon: Icons.add_location_alt_outlined,
                    title: getTranslated(
                        isForTheBill
                            ? 'select_a_billing_address'
                            : 'please_set_your_delivery_info',
                        context)!,
                    onTap: choose)
                : InkWell(
                    onTap: choose,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(Icons.location_on_outlined,
                                  size: 22, color: palette.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        [
                                          address.contactPersonName ?? '',
                                          address.name(context),
                                        ]
                                            .where((one) => one.isNotEmpty)
                                            .join(' · '),
                                        style: textBold.copyWith(
                                            fontSize: 14.5,
                                            color: palette.text)),
                                    const SizedBox(height: 3),
                                    Text(address.address ?? '',
                                        style: textRegular.copyWith(
                                            fontSize: 13.5,
                                            height: 1.55,
                                            color: palette.mutedText)),
                                    const SizedBox(height: 3),
                                    Text(address.phone ?? '',
                                        textDirection: TextDirection.ltr,
                                        style: textMedium.copyWith(
                                            fontSize: 13.5,
                                            color: palette.mutedText)),
                                  ]),
                            ),
                            const SizedBox(width: 12),
                            Text(getTranslated('change', context)!,
                                style: textBold.copyWith(
                                    fontSize: 13.5, color: palette.primary)),
                          ]),
                    ),
                  ),
          ),
        if (isGuest) CreateAccountWidget(formKey: passwordFormKey),
      ]);
    });
  }
}
