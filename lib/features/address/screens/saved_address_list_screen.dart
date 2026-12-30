import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/screens/address_list_screen.dart';
import 'package:syriapharmacy/features/address/widgets/address_shimmer.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:provider/provider.dart';

class SavedAddressListScreen extends StatefulWidget {
  final bool fromGuest;
  const SavedAddressListScreen({super.key, this.fromGuest = false});

  @override
  State<SavedAddressListScreen> createState() => _SavedAddressListScreenState();
}

class _SavedAddressListScreenState extends State<SavedAddressListScreen> {
  @override
  void initState() {
    Provider.of<AddressController>(context, listen: false).getAddressList();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AddressController>();
    final addresses = controller.addressList;
    // Watched and not selected: the place is looked up in the customer's addresses, and a selection may not ask for them.
    final chosen = context.watch<CheckoutController>().addressIndex;

    return LavkooPage(
      title: widget.fromGuest
          ? getTranslated('ADDRESS_LIST', context)!
          : getTranslated('SHIPPING_ADDRESS_LIST', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('add_new_address', context),
            onTap: () => RouterHelper.getAddNewAddressRoute(isBilling: false)),
      ),
      slivers: [
        if (addresses == null && controller.areAddressesMissing)
          SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooAskAgain(onAsk: controller.getAddressList))
        else if (addresses == null)
          const SliverToBoxAdapter(child: AddressBones())
        else if (addresses.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: NoAddressYet())
        else
          SliverList.builder(
            itemCount: addresses.length,
            itemBuilder: (context, index) => AddressTypeWidget(
              address: addresses[index],
              isFirst: index == 0,
              isLast: index == addresses.length - 1,
              isChosen: index == chosen,
              onTap: () => _choose(index, addresses[index]),
            ),
          ),
      ],
    );
  }

  void _choose(int index, AddressModel address) {
    // An address this storefront cannot be sent a parcel at is not chosen for the order (J-14). The server refuses it at the till anyway;
    // refusing the choice here is what stops a customer filling in a payment method and a coupon first and being told at the end. It can
    // only take the choice away: with the cross-border engine off the server answers nothing and nothing is refused.
    if (address.eligibility.refuses == true) {
      showCustomSnackBarWidget(address.storefrontDeliveryRefusal, context,
          snackBarType: SnackBarType.error);
      return;
    }
    context.read<CheckoutController>().setAddressIndex(index);
    Navigator.pop(context);
  }
}
