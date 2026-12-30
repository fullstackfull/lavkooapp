import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/screens/address_list_screen.dart';
import 'package:syriapharmacy/features/address/widgets/address_shimmer.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:provider/provider.dart';

class SavedBillingAddressListScreen extends StatefulWidget {
  final bool fromGuest;
  const SavedBillingAddressListScreen({super.key, this.fromGuest = false});
  @override
  State<SavedBillingAddressListScreen> createState() =>
      _SavedBillingAddressListScreenState();
}

class _SavedBillingAddressListScreenState
    extends State<SavedBillingAddressListScreen> {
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
    final chosen = context.watch<CheckoutController>().billingAddressIndex;

    return LavkooPage(
      title: getTranslated('BILLING_ADDRESS_LIST', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('add_new_address', context),
            onTap: () => RouterHelper.getAddNewAddressRoute(isBilling: true)),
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
    context.read<CheckoutController>().setBillingAddressIndex(index);
    Navigator.pop(context);
  }
}
