import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/widgets/address_shimmer.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:syriapharmacy/features/address/widgets/remove_address_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';

class AddressListScreen extends StatefulWidget {
  const AddressListScreen({super.key});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AddressController>().getAddressList(all: true);
  }

  @override
  Widget build(BuildContext context) {
    final addressController = context.watch<AddressController>();
    final addresses = addressController.addressList;

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated('addresses', context)!,
      onRefresh: () => addressController.getAddressList(all: true),
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('add_new_address', context),
            onTap: () => RouterHelper.getAddNewAddressRoute(isBilling: false)),
      ),
      slivers: [
        if (addresses == null)
          const SliverToBoxAdapter(child: AddressShimmerWidget())
        else if (addresses.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(
                isNoInternet: false,
                message: 'no_address_found',
                icon: Images.noAddress),
          )
        else
          SliverList.builder(
            itemCount: addresses.length,
            itemBuilder: (context, index) =>
                AddressItemWidget(address: addresses[index], index: index)
                    .animateListEntrance(index),
          ),
      ],
    );
  }
}

/// One address of the customer, with what can be done with it in sight instead of behind a menu.
class AddressItemWidget extends StatelessWidget {
  const AddressItemWidget(
      {super.key, required this.address, required this.index});

  final AddressModel address;
  final int index;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final who = [
      if (address.contactPersonName case final name? when name.isNotEmpty) name,
      if (address.phone case final phone? when phone.isNotEmpty)
        '\u2066$phone\u2069',
    ].join('  ·  ');

    return LavkooPanel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LavkooMark(
                icon: address.icon,
                size: 44,
                isDanger: address.refusal != null),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(address.name(context),
                            style: tajawalHeavy.copyWith(
                                fontSize: 16,
                                height: 1.4,
                                color: palette.text)),
                        LavkooStatus(getTranslated(
                            address.isBilling ?? false
                                ? 'billing_address'
                                : 'shipping_address',
                            context)!),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(address.address ?? '',
                        style: textMedium.copyWith(
                            fontSize: 14.5, height: 1.6, color: palette.text)),
                    if (address.area.isNotEmpty)
                      Text(address.area,
                          style: textRegular.copyWith(
                              fontSize: 13,
                              height: 1.6,
                              color: palette.mutedText)),
                    if (who.isNotEmpty)
                      Text(who,
                          style: textRegular.copyWith(
                              fontSize: 13,
                              height: 1.6,
                              color: palette.mutedText)),
                  ]),
            ),
          ]),
        ),
        if (address.refusal case final refusal?) AddressRefusal(refusal),
        Divider(height: 1, thickness: 1, color: palette.border),
        IntrinsicHeight(
          child: Row(children: [
            _Deed(
              icon: Icons.edit_outlined,
              label: getTranslated('edit', context)!,
              onTap: () => RouterHelper.getAddNewAddressRoute(
                  isBilling: address.isBilling,
                  address: address,
                  isEnableUpdate: true),
            ),
            VerticalDivider(width: 1, thickness: 1, color: palette.border),
            _Deed(
              icon: Icons.delete_outline_rounded,
              label: getTranslated('delete', context)!,
              isDanger: true,
              onTap: () => showModalBottomSheet(
                backgroundColor: Colors.transparent,
                context: context,
                isScrollControlled: true,
                builder: (_) => RemoveFromAddressBottomSheet(
                    addressId: address.id!, index: index),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Deed extends StatelessWidget {
  const _Deed(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.isDanger = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final color = isDanger ? palette.error : palette.primary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 8),
            Flexible(
                child: Text(label,
                    style: textBold.copyWith(fontSize: 14, color: color))),
          ]),
        ),
      ),
    );
  }
}
