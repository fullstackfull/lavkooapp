import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/widgets/address_shimmer.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:syriapharmacy/features/address/widgets/remove_address_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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
        if (addresses == null && addressController.areAddressesMissing)
          SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooAskAgain(
                  onAsk: () => addressController.getAddressList(all: true)))
        else if (addresses == null)
          const SliverToBoxAdapter(child: AddressBones())
        else if (addresses.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: NoAddressYet())
        else
          SliverList.builder(
            itemCount: addresses.length,
            itemBuilder: (context, index) => AddressStop(
              addresses[index],
              isFirst: index == 0,
              isLast: index == addresses.length - 1,
              below: _Deeds(address: addresses[index], index: index),
            ),
          ),
      ],
    );
  }
}

class NoAddressYet extends StatelessWidget {
  const NoAddressYet({super.key});

  @override
  Widget build(BuildContext context) => LavkooEmpty(
        scene: LavkooScene.pin,
        title: getTranslated('no_address_found', context)!,
        note: getTranslated('no_address_note', context),
      );
}

/// What can be done with an address, in sight instead of behind a menu.
class _Deeds extends StatelessWidget {
  const _Deeds({required this.address, required this.index});

  final AddressModel address;
  final int index;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(spacing: 22, children: [
        _deed(
          Icons.edit_outlined,
          getTranslated('edit', context)!,
          look.garden.sandText,
          () => RouterHelper.getAddNewAddressRoute(
              isBilling: address.isBilling,
              address: address,
              isEnableUpdate: true),
        ),
        _deed(
          Icons.delete_outline_rounded,
          getTranslated('delete', context)!,
          look.palette.mutedText,
          () => showModalBottomSheet(
            backgroundColor: Colors.transparent,
            context: context,
            isScrollControlled: true,
            builder: (_) => RemoveFromAddressBottomSheet(
                addressId: address.id!, index: index),
          ),
        ),
      ]),
    );
  }

  Widget _deed(IconData icon, String label, Color ink, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 19, color: ink),
            const SizedBox(width: 7),
            Text(label, style: textBold.copyWith(fontSize: 14, color: ink)),
          ]),
        ),
      );
}
