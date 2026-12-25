import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What an address is called and drawn as: the customer's home, their work, or another place.
extension AddressPlace on AddressModel {
  String get _type => (addressType ?? '').toLowerCase();

  IconData get icon => switch (_type) {
        'home' => Icons.home_outlined,
        'office' || 'workplace' => Icons.work_outline_rounded,
        _ => Icons.place_outlined,
      };

  String name(BuildContext context) =>
      getTranslated(
          switch (_type) {
            'home' => 'address_home',
            'office' || 'workplace' => 'address_office',
            _ => 'others',
          },
          context) ??
      addressType ??
      '';

  /// The city and the code under the street, without a gap where the customer wrote none.
  String get area => [city, zip, country]
      .where((part) => part != null && part.isNotEmpty && part != 'null')
      .join(' · ');

  /// What the server says about delivering here, not what this app guesses (J-14). Null while it says nothing, which is every store with
  /// the cross-border engine off. The sentence arrives in the customer's language, the same one the checkout refuses the order with.
  String? get refusal =>
      eligibility.refuses == true ? storefrontDeliveryRefusal : null;
}

/// One saved address among those an order can go to.
class AddressTypeWidget extends StatelessWidget {
  const AddressTypeWidget(
      {super.key, this.address, this.isChosen = false, this.onTap});

  final AddressModel? address;
  final bool isChosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    if (address == null) return const SizedBox.shrink();
    final refusal = address.refusal;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooChoice(
        margin: EdgeInsets.fromLTRB(16, 0, 16, refusal == null ? 10 : 4),
        leading: LavkooMark(icon: address.icon, isDanger: refusal != null),
        title: address.address ?? '',
        subtitle: [address.name(context), address.area]
            .where((part) => part.isNotEmpty)
            .join(' · '),
        isChosen: isChosen,
        onTap: onTap,
      ),
      if (refusal != null) AddressRefusal(refusal),
    ]);
  }
}

/// Why nothing can be sent to an address from the storefront the customer is on.
class AddressRefusal extends StatelessWidget {
  const AddressRefusal(this.reason, {super.key});

  final String reason;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Text(reason,
            style: textMedium.copyWith(
                fontSize: 13,
                height: 1.5,
                color: LavkooLook.of(context).palette.error)),
      );
}
