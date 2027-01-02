import 'dart:convert';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_chosen_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/widgets/address_catalog_fields_widget.dart';
import 'package:syriapharmacy/features/address/widgets/delivery_postcode_widget.dart';
import 'package:syriapharmacy/features/address/widgets/places_of_a_form.dart';
import 'package:syriapharmacy/features/address/widgets/where_i_am.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/create_account_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/helper/phone_verification_helper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/home_country.dart';

/// Where the order goes, answered in the page of the order itself: the address the customer used before is chosen for them, and a customer
/// without one writes it here instead of on a page of its own.
///
/// What is written is kept by [AddressInThePageState.settle], which the one button of the page calls before the order is made.
class AddressInThePage extends StatefulWidget {
  const AddressInThePage({
    super.key,
    required this.hasPhysical,
    required this.passwordFormKey,
    this.products = const [],
  });

  /// Whether anything is brought to the address. It is the address of the bill as well, and of the bill alone where nothing is.
  final bool hasPhysical;
  final GlobalKey<FormState> passwordFormKey;
  final List<CartModel> products;

  @override
  State<AddressInThePage> createState() => AddressInThePageState();
}

class AddressInThePageState extends State<AddressInThePage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _postcode = TextEditingController();
  late final PlacesOfAForm? _places =
      PlacesOfAForm.where(context, city: _city, postcode: _postcode);
  final FocusNode _lastNameNode = FocusNode();
  final FocusNode _phoneNode = FocusNode();
  final FocusNode _emailNode = FocusNode();
  final FocusNode _cityNode = FocusNode();
  final FocusNode _streetNode = FocusNode();

  late final AddressController _addresses = context.read<AddressController>();
  late final CheckoutController _checkout = context.read<CheckoutController>();
  late final LocationController _location = context.read<LocationController>();
  late final ProfileController _profile = context.read<ProfileController>();
  late final AuthController _auth = context.read<AuthController>();

  String _country = '';

  /// Whether the customer writes an address here. Null until it is known whether they have one already.
  bool? _isWriting;

  /// The street that was written while a saved address is shown: the page of the saved ones writes into the same field.
  String _street = '';

  /// What was kept last, as it was sent, and the number it was given: the same words are not kept twice.
  (String, int)? _kept;

  ConfigModel? get _config => context.read<SplashController>().configModel;

  bool get _hasFixedCountries => _config?.deliveryCountryRestriction == 1;

  bool get _hasFixedPostcodes => _config?.deliveryZipCodeAreaRestriction == 1;

  List<AddressModel> get _saved => _addresses.addressList ?? const [];

  int? get _chosen =>
      widget.hasPhysical ? _checkout.addressIndex : _checkout.addressOfTheBill;

  @override
  void initState() {
    super.initState();
    final country = CountryCode.fromCountryCode(
        _config?.countryCode ?? HomeCountry.current.code);
    _country = country.name ?? '';
    CountryCodeHelper.readNames();
    _auth.setCountryCode(country.dialCode ?? '', notify: false);
    _location.setLocationController('');
    _places?.open(country: country.code ?? HomeCountry.current.code);
    if (_hasFixedCountries) _addresses.getRestrictedDeliveryCountryList();
    if (_hasFixedPostcodes) _addresses.getRestrictedDeliveryZipList();

    _profile.addListener(_fillWithTheCustomer);
    _fillWithTheCustomer(isOpening: true);
    _addresses.addListener(_knowTheSavedOnes);
  }

  @override
  void dispose() {
    _profile.removeListener(_fillWithTheCustomer);
    _addresses.removeListener(_knowTheSavedOnes);
    _places?.dispose();
    for (final field in [
      _firstName,
      _lastName,
      _phone,
      _email,
      _city,
      _postcode
    ]) {
      field.dispose();
    }
    for (final node in [
      _lastNameNode,
      _phoneNode,
      _emailNode,
      _cityNode,
      _streetNode,
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  /// What the shop knows of the customer already, once, as soon as it says it. What they have written themselves meanwhile stays.
  void _fillWithTheCustomer({bool isOpening = false}) {
    final customer = _profile.userInfoModel;
    if (customer == null || !_auth.isLoggedIn()) return;
    _profile.removeListener(_fillWithTheCustomer);
    void fill(TextEditingController field, String? known) {
      if (field.text.isEmpty) field.text = known ?? '';
    }

    fill(_firstName, customer.fName);
    fill(_lastName, customer.lName);
    fill(_email, customer.email);
    final number = customer.phone ?? '';
    if (_phone.text.isNotEmpty || number.isEmpty) return;
    final code = CountryCodeHelper.getCountryCode(number) ?? '';
    if (code.isNotEmpty) _auth.setCountryCode(code, notify: !isOpening);
    _phone.text = CountryCodeHelper.extractPhoneNumber(code, number);
  }

  /// The list has come: whoever has an address does not write one, and the first of them is chosen where none is yet.
  void _knowTheSavedOnes() {
    if (_addresses.addressList == null && !_addresses.areAddressesMissing) {
      return;
    }
    if (_isWriting == null) setState(() => _isWriting = _saved.isEmpty);
    final chosen = _chosen;
    if (_isWriting! || (chosen != null && chosen < _saved.length)) return;
    if (_saved.isEmpty) {
      setState(() => _isWriting = true);
    } else {
      // The controller tells its listeners, and this one is called while another tells its own.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _saved.isNotEmpty) _choose(0);
      });
    }
  }

  void _choose(int place) => widget.hasPhysical
      ? _checkout.setAddressIndex(place)
      : _checkout.setBillingAddressIndex(place);

  void _write() {
    _location.setLocationController(_street);
    setState(() => _isWriting = true);
  }

  void _useASavedOne() {
    _street = _location.locationController.text;
    setState(() => _isWriting = false);
    if (_chosen == null) _choose(0);
  }

  /// Makes sure that the order has an address: what is written here is kept with the customer's own and chosen for it. False where a field is
  /// still to be filled, which the customer is brought to, where the shop did not take the address, and where the customer has yet to read
  /// what an order to it costs or why none goes there.
  Future<bool> settle() async {
    if (!(_isWriting ?? true)) return true;
    if (!(_form.currentState?.validate() ?? false)) {
      if (_form.currentContext case final form?) {
        await Scrollable.ensureVisible(form,
            duration: const Duration(milliseconds: 300));
      }
      return false;
    }

    final address = _asWritten();
    final words = jsonEncode(address.toJson());
    final number =
        _kept?.$1 == words && _saved.any((saved) => saved.id == _kept!.$2)
            ? _kept!.$2
            : await _keep(address);
    if (number == null || !mounted) return false;

    _kept = (words, number);
    _street = _location.locationController.text;
    _choose(_saved.indexWhere((saved) => saved.id == number));
    setState(() => _isWriting = false);

    return !StorefrontConfig.enabled || !widget.hasPhysical;
  }

  AddressModel _asWritten() {
    final kinds = _addresses.addressTypeList;
    final kind = _addresses.selectAddressIndex;

    final address = AddressModel(
      addressType: kind < kinds.length ? kinds[kind].title : 'Home',
      contactPersonName:
          '${_firstName.text.trim()} ${_lastName.text.trim()}'.trim(),
      phone: PhoneVerificationHelper.numberToCall(
          _auth.countryDialCode, _phone.text),
      email: _email.text.trim(),
      city: _city.text.trim(),
      zip: _postcode.text.trim(),
      country: CountryCodeHelper.shopNameOf(_country),
      guestId: _auth.getGuestToken(),
      isBilling: false,
      address: _location.locationController.text.trim(),
      latitude: _location.position.latitude.toString(),
      longitude: _location.position.longitude.toString(),
      regionId: _addresses.chosenRegion?.id,
      cityId: _addresses.chosenCity?.id,
      district: _addresses.addressDistrict,
      nationalAddress: _addresses.nationalAddress,
    );
    _places?.writeInto(address);

    return address;
  }

  /// The number the shop gave the address, or null where it did not take it; the customer has been told why by then.
  Future<int?> _keep(AddressModel address) async {
    final answer = await _addresses.addressServiceInterface.add(address);
    if (answer.response?.statusCode != 200) {
      ApiChecker.checkApi(answer);
      return null;
    }
    _places?.isKept();
    await _addresses.getAddressList();
    final numbers = [
      for (final saved in _saved)
        if (saved.id case final number?) number,
    ];

    return numbers.isEmpty
        ? null
        : numbers.reduce((newest, other) => other > newest ? other : newest);
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = !_auth.isLoggedIn();

    return switch (_isWriting) {
      null => const _OnItsWay(),
      false => ShippingDetailsWidget(
          hasPhysical: widget.hasPhysical,
          billingAddress: true,
          products: widget.products,
          passwordFormKey: widget.passwordFormKey,
          below: _WayAcross(
              label: 'add_new_address',
              icon: Icons.add_location_alt_outlined,
              onTap: _write),
        ),
      true => Column(children: [
          LavkooPanel(
            title: getTranslated('please_set_your_delivery_info', context),
            icon: Icons.location_on_outlined,
            child: Form(key: _form, child: _fields(isGuest)),
          ),
          if (isGuest) CreateAccountWidget(formKey: widget.passwordFormKey),
        ]),
    };
  }

  Widget _fields(bool isGuest) {
    final addresses = context.watch<AddressController>();
    final dialCode = context.watch<AuthController>().countryDialCode;
    String? words(String key) => getTranslated(key, context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (addresses.addressList?.isNotEmpty ?? false)
          _WayAcross(
              label: 'use_a_saved_address',
              icon: Icons.bookmark_border_rounded,
              padding: EdgeInsets.zero,
              onTap: _useASavedOne),
        CustomTextFieldWidget(
            required: true,
            labelText: words('first_name'),
            inputType: TextInputType.name,
            capitalization: TextCapitalization.words,
            controller: _firstName,
            nextFocus: _lastNameNode,
            validator: (value) => ValidateCheck.validateEmptyText(
                value, 'contact_person_name_is_required')),
        CustomTextFieldWidget(
            labelText: words('last_name'),
            inputType: TextInputType.name,
            capitalization: TextCapitalization.words,
            controller: _lastName,
            focusNode: _lastNameNode,
            nextFocus: _phoneNode),
        CustomTextFieldWidget(
            required: true,
            labelText: words('phone'),
            hintText: words('enter_mobile_number'),
            inputType: TextInputType.phone,
            controller: _phone,
            focusNode: _phoneNode,
            nextFocus: isGuest ? _emailNode : _cityNode,
            showCodePicker: true,
            countryDialCode: dialCode,
            onCountryChanged: (country) =>
                _auth.setCountryCode(country.dialCode!),
            validator: (value) => ValidateCheck.validatePhoneNoText(
                value, dialCode, 'phone_must_be_required')),
        if (isGuest)
          CustomTextFieldWidget(
              required: true,
              labelText: words('email'),
              inputType: TextInputType.emailAddress,
              controller: _email,
              focusNode: _emailNode,
              nextFocus: _cityNode,
              validator: ValidateCheck.validateEmail),
        if (_places case final places?)
          places.fields(hasFixedPostcodes: _hasFixedPostcodes)
        else ...[
          _countryField(addresses),
          CustomTextFieldWidget(
              required: true,
              labelText: words('city'),
              inputType: TextInputType.streetAddress,
              controller: _city,
              focusNode: _cityNode,
              nextFocus: _streetNode,
              validator: (value) =>
                  ValidateCheck.validateEmptyText(value, 'city_is_required')),
        ],
        CustomTextFieldWidget(
            required: true,
            labelText: words('area_street_and_landmark'),
            hintText: words('delivery_address_hint'),
            inputType: TextInputType.streetAddress,
            inputAction: TextInputAction.done,
            controller: _location.locationController,
            focusNode: _streetNode,
            validator: (value) =>
                ValidateCheck.validateEmptyText(value, 'address_is_required')),
        const WhereIAm(),
        if (_places == null) ...[
          if (_hasFixedPostcodes) DeliveryPostcodeWidget(postcode: _postcode),
          // The region and the city of the central catalogue. It draws nothing where the shop has none.
          const AddressCatalogFieldsWidget(),
        ],
      ],
    );
  }

  Widget _countryField(AddressController addresses) {
    final label = getTranslated('country', context)!;
    if (!_hasFixedCountries) {
      return CodePickerWidget.named(
          label: label,
          initialSelection: _country,
          onChanged: (country) => _country = country.name!);
    }
    final countries = {...addresses.restrictedCountryList}.toList();
    if (countries.isNotEmpty && !countries.contains(_country)) {
      _country = countries.first;
    }

    return LavkooChosenField<String>(
        label: label,
        isRequired: true,
        choices: countries,
        chosen: countries.contains(_country) ? _country : null,
        nameOf: (country) => CountryCodeHelper.nameOf(context, country),
        whenMissing: getTranslated('country_is_required', context),
        onChoose: (country) => setState(() => _country = country));
  }
}

/// The way from a saved address to a new one, and back.
class _WayAcross extends StatelessWidget {
  const _WayAcross({
    required this.label,
    required this.icon,
    required this.onTap,
    this.padding =
        const EdgeInsets.fromLTRB(LavkooPage.gutter, 0, LavkooPage.gutter, 18),
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: padding,
      child: LavkooButton(
          look: look,
          isQuiet: true,
          label: getTranslated(label, context)!,
          icon: Icon(icon, size: 20, color: look.garden.sandText),
          onTap: onTap),
    );
  }
}

/// The address in the shape it will have, while the shop is asked for it.
class _OnItsWay extends StatelessWidget {
  const _OnItsWay();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: LavkooPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              LavkooBone.line(16, share: .4),
              LavkooBone.line(22, share: .7),
              const LavkooBone(height: 48),
            ],
          ),
        ),
      );
}
