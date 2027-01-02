import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_chosen_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/widgets/address_catalog_fields_widget.dart';
import 'package:syriapharmacy/features/address/widgets/address_label.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:syriapharmacy/features/address/widgets/delivery_postcode_widget.dart';
import 'package:syriapharmacy/features/address/widgets/places_of_a_form.dart';
import 'package:syriapharmacy/features/address/widgets/where_i_am.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/helper/phone_verification_helper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class AddNewAddressScreen extends StatefulWidget {
  final bool isEnableUpdate;
  final bool fromCheckout;
  final AddressModel? address;
  final bool? isBilling;
  const AddNewAddressScreen(
      {super.key,
      this.isEnableUpdate = false,
      this.address,
      this.fromCheckout = false,
      this.isBilling});

  @override
  State<AddNewAddressScreen> createState() => _AddNewAddressScreenState();
}

class _AddNewAddressScreenState extends State<AddNewAddressScreen> {
  final TextEditingController _contactPersonNameController =
      TextEditingController();
  final TextEditingController _contactPersonEmailController =
      TextEditingController();
  final TextEditingController _contactPersonNumberController =
      TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipCodeController = TextEditingController();
  final TextEditingController _countryCodeController = TextEditingController();
  late final PlacesOfAForm? _places = PlacesOfAForm.where(context,
      city: _cityController, postcode: _zipCodeController);
  final FocusNode _addressNode = FocusNode();
  final FocusNode _nameNode = FocusNode();
  final FocusNode _emailNode = FocusNode();
  final FocusNode _numberNode = FocusNode();
  final FocusNode _cityNode = FocusNode();

  final GlobalKey<FormState> _addressFormKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final addresses = context.read<AddressController>();
    final country = CountryCode.fromCountryCode(
        context.read<SplashController>().configModel!.countryCode!);

    CountryCodeHelper.readNames();
    context
        .read<AuthController>()
        .setCountryCode(country.dialCode!, notify: false);
    _countryCodeController.text = country.name ?? '';
    _places?.open(country: country.code!, existing: widget.address);
    addresses.getAddressType();
    addresses.getRestrictedDeliveryCountryList();
    addresses.getRestrictedDeliveryZipList();

    if (widget.isEnableUpdate && widget.address != null) {
      _fillFrom(widget.address!);
    } else {
      // The street belongs to the page that was open before this one.
      context.read<LocationController>().setLocationController('');
      _fillWithTheCustomer();
    }
  }

  @override
  void dispose() {
    _places?.dispose();
    for (final field in [
      _contactPersonNameController,
      _contactPersonEmailController,
      _contactPersonNumberController,
      _cityController,
      _zipCodeController,
      _countryCodeController,
    ]) {
      field.dispose();
    }
    for (final node in [
      _addressNode,
      _nameNode,
      _emailNode,
      _numberNode,
      _cityNode,
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  void _fillFrom(AddressModel address) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fallback =
          context.read<SplashController>().configModel?.defaultLocation;
      context.read<LocationController>().updateMapPosition(
          CameraPosition(
              target: LatLng(_degrees(address.latitude, fallback?.lat),
                  _degrees(address.longitude, fallback?.lng))),
          true,
          address.address,
          context);
    });
    _contactPersonNameController.text = address.contactPersonName ?? '';
    _contactPersonEmailController.text = address.email ?? '';
    _countryCodeController.text = address.country ?? '';
    _cityController.text = address.city ?? '';
    _zipCodeController.text = address.zip ?? '';
    context.read<AddressController>().updateAddressIndex(
        switch (address.addressType?.toLowerCase()) {
          'home' => 0,
          'office' || 'workplace' => 1,
          _ => 2,
        },
        false);
    _fillNumber(address.phone);
  }

  static double _degrees(String? kept, String? fallback) {
    final isKept = kept != null && kept.isNotEmpty && kept != '0';
    return double.tryParse((isKept ? kept : fallback) ?? '') ?? 0;
  }

  void _fillWithTheCustomer() {
    final customer = context.read<ProfileController>().userInfoModel;
    if (customer == null) return;
    _contactPersonNameController.text =
        '${customer.fName ?? ''} ${customer.lName ?? ''}'.trim();
    _fillNumber(customer.phone);
  }

  void _fillNumber(String? number) {
    if (number == null || number.isEmpty) return;
    final code = CountryCodeHelper.getCountryCode(number);
    if (code != null && code.isNotEmpty) {
      context.read<AuthController>().setCountryCode(code, notify: false);
    }
    _contactPersonNumberController.text =
        CountryCodeHelper.extractPhoneNumber(code ?? '', number);
  }

  @override
  Widget build(BuildContext context) {
    final addressController = context.watch<AddressController>();
    final locationController = context.watch<LocationController>();
    final dialCode = context.watch<AuthController>().countryDialCode;
    final isGuest = !context.read<AuthController>().isLoggedIn();

    if (_hasFixedCountries &&
        addressController.restrictedCountryList.isNotEmpty &&
        !addressController.restrictedCountryList
            .contains(_countryCodeController.text)) {
      _countryCodeController.text = addressController.restrictedCountryList[0];
    }

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated(
          widget.isEnableUpdate ? 'update_address' : 'add_new_address',
          context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
          isLoading: addressController.isLoading,
          buttonText: getTranslated(
              widget.isEnableUpdate ? 'update_address' : 'save_location',
              context),
          onTap: locationController.loading
              ? null
              : () => _save(addressController, locationController),
        ),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Form(
            key: _addressFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label(addressController, locationController, dialCode),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(children: [
                    LavkooFieldGroup(getTranslated('where_it_goes', context)!,
                        children: [
                          const WhereIAm(),
                          CustomTextFieldWidget(
                              labelText:
                                  getTranslated('delivery_address', context),
                              hintText: getTranslated(
                                  'delivery_address_hint', context),
                              inputType: TextInputType.streetAddress,
                              focusNode: _addressNode,
                              required: true,
                              nextFocus: _cityNode,
                              controller: locationController.locationController,
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(
                                      value, 'address_is_required')),
                          if (_places case final places?)
                            places.fields(hasFixedPostcodes: _hasFixedPostcodes)
                          else ...[
                            CustomTextFieldWidget(
                                labelText: getTranslated('city', context),
                                inputType: TextInputType.streetAddress,
                                focusNode: _cityNode,
                                required: true,
                                nextFocus: _nameNode,
                                controller: _cityController,
                                validator: (value) =>
                                    ValidateCheck.validateEmptyText(
                                        value, 'city_is_required')),
                            _country(addressController),
                            if (_hasFixedPostcodes) ...[
                              DeliveryPostcodeWidget(
                                  postcode: _zipCodeController),
                            ],
                            // The central catalogue's region, city, district and National Address (J-14). Draws nothing at all unless this
                            // build asks for the catalogue and the store has rows in it.
                            AddressCatalogFieldsWidget(
                                existing: widget.address),
                          ],
                        ]),
                    LavkooFieldGroup(getTranslated('who_receives_it', context)!,
                        padding: EdgeInsets.zero,
                        children: [
                          CustomTextFieldWidget(
                              required: true,
                              labelText: getTranslated(
                                  'enter_contact_person_name', context),
                              inputType: TextInputType.name,
                              controller: _contactPersonNameController,
                              focusNode: _nameNode,
                              nextFocus: _numberNode,
                              capitalization: TextCapitalization.words,
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(value,
                                      'contact_person_name_is_required')),
                          CustomTextFieldWidget(
                              required: true,
                              labelText: getTranslated('phone', context),
                              hintText:
                                  getTranslated('enter_mobile_number', context),
                              controller: _contactPersonNumberController,
                              focusNode: _numberNode,
                              nextFocus: isGuest ? _emailNode : null,
                              showCodePicker: true,
                              countryDialCode: dialCode,
                              onCountryChanged: (country) => context
                                  .read<AuthController>()
                                  .setCountryCode(country.dialCode!),
                              validator: (value) =>
                                  ValidateCheck.validatePhoneNoText(value,
                                      dialCode, 'phone_must_be_required'),
                              inputAction: isGuest
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              inputType: TextInputType.phone),
                          if (isGuest)
                            CustomTextFieldWidget(
                                required: true,
                                labelText: getTranslated('email', context),
                                inputType: TextInputType.emailAddress,
                                controller: _contactPersonEmailController,
                                focusNode: _emailNode,
                                inputAction: TextInputAction.done,
                                validator: ValidateCheck.validateEmail),
                        ]),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(AddressController addresses, LocationController location,
          String? dialCode) =>
      ListenableBuilder(
        listenable: Listenable.merge([
          location.locationController,
          _contactPersonNameController,
          _contactPersonNumberController,
          _cityController,
          _countryCodeController,
          _zipCodeController,
        ]),
        builder: (context, _) => AddressLabel(
          name: _contactPersonNameController.text,
          street: location.locationController.text,
          area: AddressModel(
                  city: _cityController.text.trim(),
                  country: _countryCodeController.text,
                  zip: _zipCodeController.text)
              .area(context),
          phone: _contactPersonNumberController.text.isEmpty
              ? ''
              : '$dialCode ${_contactPersonNumberController.text}',
          places: [
            for (final type in addresses.addressTypeList)
              (
                icon: AddressModel(addressType: type.title).icon,
                name: AddressModel(addressType: type.title).name(context)
              ),
          ],
          place: addresses.selectAddressIndex,
          onPlace: (index) => addresses.updateAddressIndex(index, true),
        ),
      );

  /// Whether the shop delivers to a list of countries of its own.
  bool get _hasFixedCountries =>
      context
          .read<SplashController>()
          .configModel!
          .deliveryCountryRestriction ==
      1;

  bool get _hasFixedPostcodes =>
      context
          .read<SplashController>()
          .configModel!
          .deliveryZipCodeAreaRestriction ==
      1;

  Widget _country(AddressController addressController) {
    final label = getTranslated('country', context)!;
    if (!_hasFixedCountries) {
      return CodePickerWidget.named(
        label: label,
        onChanged: (country) => _countryCodeController.text = country.name!,
        initialSelection: _countryCodeController.text,
      );
    }
    final countries = {...addressController.restrictedCountryList}.toList();

    return LavkooChosenField<String>(
      label: label,
      isRequired: true,
      choices: countries,
      chosen: countries.contains(_countryCodeController.text)
          ? _countryCodeController.text
          : null,
      nameOf: (country) => CountryCodeHelper.nameOf(context, country),
      whenMissing: getTranslated('country_is_required', context),
      onChoose: (country) =>
          setState(() => _countryCodeController.text = country),
    );
  }

  Future<void> _save(
      AddressController addresses, LocationController location) async {
    if (!(_addressFormKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthController>();
    final address = AddressModel(
      addressType:
          addresses.addressTypeList[addresses.selectAddressIndex].title,
      contactPersonName: _contactPersonNameController.text,
      phone: PhoneVerificationHelper.numberToCall(
          auth.countryDialCode, _contactPersonNumberController.text),
      email: _contactPersonEmailController.text.trim(),
      city: _cityController.text,
      zip: _zipCodeController.text.trim(),
      country: CountryCodeHelper.shopNameOf(_countryCodeController.text),
      guestId: auth.getGuestToken(),
      isBilling: widget.isBilling ?? false,
      address: location.locationController.text,
      latitude: location.position.latitude.toString(),
      longitude: location.position.longitude.toString(),
      // All four are null unless the catalogue was offered and used, and a null is left out of the body rather than sent as one.
      regionId: addresses.chosenRegion?.id,
      cityId: addresses.chosenCity?.id,
      district: addresses.addressDistrict,
      nationalAddress: addresses.nationalAddress,
    );

    _places?.writeInto(address);

    if (widget.isEnableUpdate) {
      address.id = widget.address!.id;
      await addresses.updateAddress(context,
          addressModel: address, addressId: address.id);
      return;
    }
    final known = {for (final one in addresses.addressList ?? const []) one.id};
    final answer = await addresses.addAddress(address);
    if (answer.response?.statusCode != 200 || !mounted) return;
    _places?.isKept();
    final written =
        addresses.addressList?.indexWhere((one) => !known.contains(one.id)) ??
            -1;
    if (widget.fromCheckout && written != -1) {
      context.read<CheckoutController>().setAddressIndex(written);
    }
    Navigator.pop(context);
  }
}
