import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where the order goes, beside the pin that marks it, and whose name the bill is in. The address folds away for one who has read it.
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
    final motion = LavkooMotion.of(context);
    final isOneAddress = shipping != null && billing?.id == shipping.id;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 4, 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const LavkooStill(LavkooScene.pin, size: 72),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _head(context, motion),
                AnimatedSize(
                  duration: motion.duration,
                  curve: motion.curve,
                  alignment: Alignment.topCenter,
                  child: !_isOpen
                      ? const SizedBox(width: double.infinity)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (shipping != null)
                              _Address(
                                  name: shipping.contactPersonName,
                                  phone: shipping.phone,
                                  kind: shipping.addressType,
                                  address: shipping.address,
                                  place: [
                                    shipping.city,
                                    shipping.zip,
                                    shipping.country
                                  ]),
                            if (isOneAddress)
                              const _BilledThere()
                            else if (billing != null)
                              _Address(
                                  title: getTranslated(
                                      'billing_address', context),
                                  name: billing.contactPersonName,
                                  phone: billing.phone,
                                  kind: billing.addressType,
                                  address: billing.address,
                                  place: [
                                    billing.city,
                                    billing.zip,
                                    billing.country
                                  ]),
                          ],
                        ),
                ),
              ]),
        ),
      ]),
    );
  }

  Widget _head(BuildContext context, LavkooMotion motion) {
    final palette = LavkooLook.of(context).palette;

    return Row(children: [
      Expanded(
        child: Text(getTranslated('shipping_address', context)!,
            style: tajawalHeavy.copyWith(fontSize: 17, color: palette.text)),
      ),
      IconButton(
        tooltip: _isOpen
            ? MaterialLocalizations.of(context).expandedIconTapHint
            : MaterialLocalizations.of(context).collapsedIconTapHint,
        onPressed: () => setState(() => _isOpen = !_isOpen),
        icon: AnimatedRotation(
          turns: _isOpen ? .5 : 0,
          duration: motion.duration,
          child:
              Icon(Icons.keyboard_arrow_down_rounded, color: palette.mutedText),
        ),
      ),
    ]);
  }
}

class _BilledThere extends StatelessWidget {
  const _BilledThere();

  @override
  Widget build(BuildContext context) => Text(
      '${getTranslated('billing_address', context)}: '
      '${getTranslated('same_as_shipping_address', context)}',
      style: textRegular.copyWith(
          fontSize: 14,
          height: 1.6,
          color: LavkooLook.of(context).palette.mutedText));
}

class _Address extends StatelessWidget {
  const _Address(
      {this.title,
      required this.name,
      required this.phone,
      required this.kind,
      required this.address,
      required this.place});

  /// Above the second address of an order alone: the first stands under the headline.
  final String? title;
  final String? name;
  final String? phone;
  final String? kind;
  final String? address;
  final List<String?> place;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final style =
        textRegular.copyWith(fontSize: 14, height: 1.6, color: palette.text);
    final kind = this.kind;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 12, bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Text(title,
                style:
                    tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
          ),
        Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (name case final name? when name.isNotEmpty)
                Text(name, style: style.merge(textBold)),
              if (kind != null && kind.isNotEmpty)
                Text(getTranslated(kind.toLowerCase(), context) ?? kind,
                    style: style.copyWith(color: palette.mutedText)),
            ]),
        if (address case final address? when address.isNotEmpty)
          Text(address, style: style),
        Wrap(spacing: 10, children: [
          for (final part in place)
            if (part != null && part.isNotEmpty)
              Text(part, style: style.copyWith(color: palette.mutedText)),
        ]),
        if (phone case final phone? when phone.isNotEmpty)
          Text('\u2066$phone\u2069', style: style),
      ]),
    );
  }
}
