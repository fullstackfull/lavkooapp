import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/utill/images.dart';

class AddressTypeWidget extends StatelessWidget {
  final AddressModel? address;
  const AddressTypeWidget({super.key, this.address});

  @override
  Widget build(BuildContext context) {
    // What the server says about delivering here, not what this app guesses (J-14). Nothing is drawn while it says nothing, which is
    // every store with the cross-border engine off.
    final String? refusal = address?.eligibility.refuses == true
        ? address?.storefrontDeliveryRefusal
        : null;

    return ListTile(
      leading: Image.asset(
          address?.addressType == 'home'
              ? Images.homeImage
              : address!.addressType == 'office'
                  ? Images.bag
                  : Images.moreImage,
          color: Theme.of(context).textTheme.bodyLarge?.color,
          height: 30,
          width: 30),
      title: Text(address?.address ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault)),
      // The sentence arrives already in the customer's language, because the server translates it for the `lang` header every request
      // carries -- the same key the checkout refuses the order with, so what a customer reads before they try and what they read if they
      // try anyway are the same sentence.
      subtitle: refusal == null
          ? null
          : Text(refusal,
              style: textRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).colorScheme.error)),
    );
  }
}
