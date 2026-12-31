import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/create_account_widget.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where the order goes, and an account for a guest who wants one with it. The bill goes where the parcel goes; the customer is not
/// asked for a second address.
class ShippingDetailsWidget extends StatelessWidget {
  final bool hasPhysical;
  final bool billingAddress;
  final GlobalKey<FormState> passwordFormKey;

  /// What goes there.
  final List<CartModel> products;

  /// What stands right under the door, such as the way to another address.
  final Widget? below;

  const ShippingDetailsWidget({
    super.key,
    required this.hasPhysical,
    required this.billingAddress,
    required this.passwordFormKey,
    this.products = const [],
    this.below,
  });

  @override
  Widget build(BuildContext context) {
    final bool isGuest =
        !Provider.of<AuthController>(context, listen: false).isLoggedIn();

    return Consumer2<CheckoutController, AddressController>(
        builder: (context, checkout, addresses, _) {
      final isForTheBill = !hasPhysical && billingAddress;
      final list = addresses.addressList ?? const <AddressModel>[];

      return Column(children: [
        if (hasPhysical || isForTheBill)
          _Door(
            isForTheBill: isForTheBill,
            address:
                isForTheBill ? checkout.billAddress : checkout.deliveryAddress,
            hasSaved: list.isNotEmpty,
            refusal: isForTheBill ? null : checkout.deliveryAddressRefusal,
            products: products,
            onChoose: () => isForTheBill
                ? RouterHelper.getSavedBillingAddressListRoute(
                    fromGuest: isGuest)
                : RouterHelper.getSavedAddressListRoute(fromGuest: isGuest),
          ),
        if (below case final below?) below,
        if (isGuest) CreateAccountWidget(formKey: passwordFormKey),
      ]);
    });
  }
}

/// The door the parcel is brought to: who opens it, in which street, and what is brought.
class _Door extends StatelessWidget {
  const _Door({
    required this.isForTheBill,
    required this.address,
    required this.hasSaved,
    required this.refusal,
    required this.products,
    required this.onChoose,
  });

  final bool isForTheBill;
  final AddressModel? address;

  /// Whether there is an address to choose from.
  final bool hasSaved;

  /// Why nothing can be sent there.
  final String? refusal;
  final List<CartModel> products;
  final VoidCallback onChoose;

  static const double _doorHeight = 128;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(
          LavkooPage.gutter, 2, LavkooPage.gutter, 18),
      padding: EdgeInsets.zero,
      light: const StageLight(at: .8, floor: .7, spread: .5, strength: .8),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onChoose,
          customBorder: RoundedRectangleBorder(borderRadius: look.stageCorners),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 12, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(child: _Words(isForTheBill, address, hasSaved)),
                  const LavkooStill(LavkooScene.door, size: _doorHeight),
                ]),
                if (refusal case final refusal?) _Refusal(refusal),
                if (products.isNotEmpty) _Brought(products),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.isForTheBill, this.address, this.hasSaved);

  final bool isForTheBill;
  final AddressModel? address;
  final bool hasSaved;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.6, color: night.palette.mutedText);
    final heading = isForTheBill ? 'billing_address' : 'delivery_to';
    final asked = isForTheBill
        ? 'select_a_billing_address'
        : hasSaved
            ? 'select_a_shipping_address'
            : 'please_set_your_delivery_info';
    final act = this.address != null
        ? 'change'
        : hasSaved
            ? 'select'
            : 'add_new_address';
    final address = this.address;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(getTranslated(heading, context)!,
            style: textMedium.copyWith(
                fontSize: 13.5, height: 1.4, color: night.garden.sandBright)),
        const SizedBox(height: 4),
        Text(
          address == null
              ? getTranslated(asked, context)!
              : address.contactPersonName ?? '',
          style: tajawalHeavy.copyWith(
              fontSize: 20, height: 1.35, color: night.palette.text),
        ),
        if (address != null) ...[
          const SizedBox(height: 4),
          Text(address.address ?? '',
              maxLines: 3, overflow: TextOverflow.ellipsis, style: quiet),
          Text(address.phone ?? '',
              textDirection: TextDirection.ltr, style: quiet),
        ],
        const SizedBox(height: 10),
        _Pill(getTranslated(act, context)!),
      ],
    );
  }
}

/// Says what a touch of the stage does.
class _Pill extends StatelessWidget {
  const _Pill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: night.garden.sandBright),
      ),
      child: Text(label,
          style: textBold.copyWith(
              fontSize: 14, height: 1.3, color: night.garden.sandBright)),
    );
  }
}

class _Refusal extends StatelessWidget {
  const _Refusal(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 12, end: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.wrong_location_outlined,
            size: 20, color: night.palette.warning),
        const SizedBox(width: 8),
        Expanded(
          child: Text(words,
              style: textMedium.copyWith(
                  fontSize: 14, height: 1.5, color: night.palette.text)),
        ),
      ]),
    );
  }
}

/// The products at the door, as many as stand beside each other, and how many there are.
class _Brought extends StatelessWidget {
  const _Brought(this.products);

  final List<CartModel> products;

  static const int _most = 5;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final pieces = products.fold(0, (sum, line) => sum + (line.quantity ?? 0));

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16, end: 8),
      child: Row(children: [
        for (final line in products.take(_most))
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LavkooNiche(
              width: 42,
              height: 52,
              child: CustomImageWidget(
                  image: '${line.productInfo?.thumbnailFullUrl?.path}',
                  drawnWidth: 42),
            ),
          ),
        Expanded(
          child: Text(countOfPieces(context, pieces),
              textAlign: TextAlign.end,
              style: textMedium.copyWith(
                  fontSize: 14, color: night.palette.mutedText)),
        ),
      ]),
    );
  }
}
