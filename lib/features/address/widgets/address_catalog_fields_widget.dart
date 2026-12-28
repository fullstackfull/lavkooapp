import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_chosen_field.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_catalog_models.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The four fields a Saudi address is built from in the central catalogue: the
/// region and the city by their ids, the district, and the National Address
/// (J-14).
///
/// **It draws nothing at all unless there is something to offer.** The build has
/// to know how to ask for the catalogue (`AddressCatalogConfig`) and the store
/// has to have rows in it. A store whose catalogue has not been imported answers
/// an empty list, and then the form is the one this app has always had -- free
/// text, the shop-wide country and zip lists -- rather than two empty pickers
/// nobody can get past.
///
/// **The ids are the keys and the names never are.** A courier's coverage, a
/// warehouse and a marketplace are mapped to a city by its id, so what this
/// writes onto the address is `region_id` and `city_id`; the names are shown and
/// matched against nothing. The free-text city field above it is left alone, and
/// `zip` is never derived from the National Address.
///
/// The region and the city are required once they are offered, because an
/// address saved with one of them missing would pass this form and then fail
/// every coverage check afterwards with nothing on the screen to say why. The
/// district and the National Address are not: the platform's own `soft` mode
/// stores an address that has only part of this.
class AddressCatalogFieldsWidget extends StatefulWidget {
  /// The address being edited, so that the form opens on the region, the city,
  /// the district and the National Address it already holds. Null when a new
  /// address is being added.
  final AddressModel? existing;

  const AddressCatalogFieldsWidget({super.key, this.existing});

  @override
  State<AddressCatalogFieldsWidget> createState() =>
      _AddressCatalogFieldsWidgetState();
}

class _AddressCatalogFieldsWidgetState
    extends State<AddressCatalogFieldsWidget> {
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _nationalAddressController =
      TextEditingController();
  final FocusNode _districtNode = FocusNode();
  final FocusNode _nationalAddressNode = FocusNode();

  @override
  void initState() {
    super.initState();

    _districtController.text = widget.existing?.district ?? '';
    _nationalAddressController.text = widget.existing?.nationalAddress ?? '';

    // Read after the first frame, so that nothing notifies listeners while the tree is being
    // built, and the context is read HERE rather than inside the asynchronous part.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _openOnTheCatalogue(
            Provider.of<AddressController>(context, listen: false));
      }
    });
  }

  /// Starts the form on what the address already holds: a clean choice, then the
  /// regions, then the region and the city of the address being edited.
  Future<void> _openOnTheCatalogue(AddressController addressController) async {
    // A fresh form, so that nothing a previous one chose is saved onto this address.
    addressController.forgetAddressCatalogChoice();
    await addressController.loadAddressRegions();
    await addressController.seedAddressCatalogChoice(widget.existing);
  }

  @override
  void dispose() {
    _districtController.dispose();
    _nationalAddressController.dispose();
    _districtNode.dispose();
    _nationalAddressNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final addresses = context.watch<AddressController>();
    if (!addresses.addressCatalogIsOffered) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooChosenField<AddressRegionModel>(
        label: getTranslated('address_region', context)!,
        isRequired: true,
        choices: addresses.addressRegions,
        chosen: _held(addresses.addressRegions, addresses.chosenRegion,
            (region) => region.id),
        nameOf: (region) => region.name,
        whenMissing: getTranslated('address_catalog_choice_required', context),
        onChoose: addresses.chooseAddressRegion,
      ),
      const SizedBox(height: 12),
      LavkooChosenField<AddressCityModel>(
        label: getTranslated('address_city_from_catalog', context)!,
        isRequired: true,
        choices: addresses.addressCities,
        chosen: _held(
            addresses.addressCities, addresses.chosenCity, (city) => city.id),
        nameOf: (city) => city.name,
        whenMissing: getTranslated('address_catalog_choice_required', context),
        // Quiet rather than hidden until a region is chosen, so that the order of the two is seen.
        onChoose:
            addresses.chosenRegion == null ? null : addresses.chooseAddressCity,
      ),
      const SizedBox(height: 12),
      CustomTextFieldWidget(
        labelText: getTranslated('address_district', context),
        inputType: TextInputType.streetAddress,
        focusNode: _districtNode,
        nextFocus: _nationalAddressNode,
        controller: _districtController,
        onChanged: addresses.writeAddressDistrict,
      ),
      const SizedBox(height: 12),
      CustomTextFieldWidget(
        labelText: getTranslated('national_address', context),
        hintText: getTranslated('national_address_hint', context),
        focusNode: _nationalAddressNode,
        controller: _nationalAddressController,
        onChanged: addresses.writeNationalAddress,
      ),
    ]);
  }

  /// The row of the list that is chosen, found by its key: a list read again holds other objects, and a row that has gone from the
  /// catalogue has to be chosen anew.
  T? _held<T>(List<T> rows, T? chosen, int Function(T row) keyOf) =>
      chosen == null
          ? null
          : rows.where((row) => keyOf(row) == keyOf(chosen)).firstOrNull;
}
