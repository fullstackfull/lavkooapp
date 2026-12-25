import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where the order goes, and whose name the bill is in. Folds away for one who has read it.
class ShippingAndBillingWidget extends StatefulWidget {
  final OrderDetailsController orderProvider;
  const ShippingAndBillingWidget({super.key, required this.orderProvider});

  @override
  State<ShippingAndBillingWidget> createState() =>
      _ShippingAndBillingWidgetState();
}

class _ShippingAndBillingWidgetState extends State<ShippingAndBillingWidget> {
  bool _isOpen = true;

  @override
  Widget build(BuildContext context) {
    final order = widget.orderProvider.orders;
    final shipping = order?.shippingAddressData;
    final billing = order?.billingAddressData;
    if (order?.orderType == 'POS' || (shipping == null && billing == null)) {
      return const SizedBox.shrink();
    }

    final palette = LavkooLook.of(context).palette;
    final time = LavkooMotion.of(context).duration;

    return LavkooPanel(
      title: getTranslated('address', context),
      icon: Icons.place_outlined,
      trailing: IconButton(
        tooltip: _isOpen
            ? MaterialLocalizations.of(context).expandedIconTapHint
            : MaterialLocalizations.of(context).collapsedIconTapHint,
        onPressed: () => setState(() => _isOpen = !_isOpen),
        icon: AnimatedRotation(
          turns: _isOpen ? .5 : 0,
          duration: time,
          child:
              Icon(Icons.keyboard_arrow_down_rounded, color: palette.mutedText),
        ),
      ),
      child: AnimatedSize(
        duration: time,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: !_isOpen
            ? const SizedBox(width: double.infinity)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (shipping != null)
                    _Address(
                      title: getTranslated('shipping_address', context)!,
                      name: shipping.contactPersonName,
                      phone: shipping.phone,
                      kind: shipping.addressType,
                      address: shipping.address,
                      place: [shipping.city, shipping.zip, shipping.country],
                    ),
                  if (shipping != null && billing != null)
                    Divider(height: 26, thickness: .8, color: palette.border),
                  if (billing != null)
                    billing.id == shipping?.id
                        ? Row(children: [
                            Icon(Icons.check_circle_outline_rounded,
                                size: 18, color: palette.success),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  '${getTranslated('billing_address', context)}: '
                                  '${getTranslated('same_as_shipping_address', context)}',
                                  style: textRegular.copyWith(
                                      fontSize: 13, color: palette.mutedText)),
                            ),
                          ])
                        : _Address(
                            title: getTranslated('billing_address', context)!,
                            name: billing.contactPersonName,
                            phone: billing.phone,
                            kind: billing.addressType,
                            address: billing.address,
                            place: [billing.city, billing.zip, billing.country],
                          ),
                ],
              ),
      ),
    );
  }
}

class _Address extends StatelessWidget {
  const _Address(
      {required this.title,
      required this.name,
      required this.phone,
      required this.kind,
      required this.address,
      required this.place});

  final String title;
  final String? name;
  final String? phone;
  final String? kind;
  final String? address;
  final List<String?> place;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final kind = this.kind;
    final where = place.whereType<String>().where((part) => part.isNotEmpty);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(title,
              style:
                  textMedium.copyWith(fontSize: 13, color: palette.mutedText)),
          if (kind != null && kind.isNotEmpty)
            LavkooStatus(getTranslated(kind.toLowerCase(), context) ?? kind),
        ],
      ),
      const SizedBox(height: 6),
      if (name case final name? when name.isNotEmpty)
        Text(name, style: textBold.copyWith(fontSize: 15, color: palette.text)),
      if (address case final address? when address.isNotEmpty)
        Text(address,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.6, color: palette.text)),
      if (where.isNotEmpty)
        Text(where.join(' · '),
            style: textRegular.copyWith(
                fontSize: 14, height: 1.6, color: palette.mutedText)),
      if (phone case final phone? when phone.isNotEmpty)
        Text('\u2066$phone\u2069',
            style: textMedium.copyWith(
                fontSize: 14, height: 1.6, color: palette.text)),
    ]);
  }
}
