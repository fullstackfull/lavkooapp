import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/address/widgets/address_type_widget.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart'
    as config;
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/widgets/address_catalog_fields_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/success_dialog_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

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
  final FocusNode _addressNode = FocusNode();
  final FocusNode _nameNode = FocusNode();
  final FocusNode _emailNode = FocusNode();
  final FocusNode _numberNode = FocusNode();
  final FocusNode _cityNode = FocusNode();
  final FocusNode _zipNode = FocusNode();
  GoogleMapController? _controller;
  CameraPosition? _cameraPosition;
  bool _updateAddress = true;
  Address? _address;
  late LatLng _defaut;

  final GlobalKey<FormState> _addressFormKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    config.DefaultLocation? dLocation =
        Provider.of<SplashController>(context, listen: false)
            .configModel
            ?.defaultLocation;
    _defaut = LatLng(double.parse(dLocation?.lat ?? '0'),
        double.parse(dLocation?.lng ?? '0'));

    if (widget.isBilling!) {
      _address = Address.billing;
    } else {
      _address = Address.shipping;
    }

    CountryCodeHelper.readShopNames();
    Provider.of<AuthController>(context, listen: false).setCountryCode(
        CountryCode.fromCountryCode(
                Provider.of<SplashController>(context, listen: false)
                    .configModel!
                    .countryCode!)
            .dialCode!,
        notify: false);
    _countryCodeController.text = CountryCode.fromCountryCode(
                Provider.of<SplashController>(context, listen: false)
                    .configModel!
                    .countryCode!)
            .name ??
        '';
    Provider.of<AddressController>(context, listen: false).getAddressType();
    Provider.of<AddressController>(context, listen: false)
        .getRestrictedDeliveryCountryList();
    Provider.of<AddressController>(context, listen: false)
        .getRestrictedDeliveryZipList();

    // Where the phone is says nothing of an address that is already written.
    if (!widget.isEnableUpdate || widget.address == null) {
      _checkPermission(
          () => Provider.of<LocationController>(context, listen: false)
              .getCurrentLocation(context, true, mapController: _controller),
          context);
    }
    if (widget.isEnableUpdate && widget.address != null) {
      _updateAddress = false;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Provider.of<LocationController>(context, listen: false).updateMapPosition(
            CameraPosition(
                target: LatLng(
              (widget.address!.latitude != null &&
                      widget.address!.latitude != '0' &&
                      widget.address!.latitude != '')
                  ? double.parse(widget.address!.latitude!)
                  : _defaut.latitude,
              (widget.address!.longitude != null &&
                      widget.address!.longitude != '0' &&
                      widget.address!.longitude != '')
                  ? double.parse(widget.address!.longitude!)
                  : _defaut.longitude,
            )),
            true,
            widget.address!.address,
            context);
      });
      _contactPersonNameController.text =
          '${widget.address?.contactPersonName}';
      _countryCodeController.text = '${widget.address?.country}';
      _contactPersonEmailController.text = '${widget.address?.email}';
      // _contactPersonNumberController.text = '${widget.address?.phone}';
      _cityController.text = '${widget.address?.city}';
      _zipCodeController.text = '${widget.address?.zip}';
      context.read<AddressController>().updateAddressIndex(
          switch (widget.address!.addressType?.toLowerCase()) {
            'home' => 0,
            'office' || 'workplace' => 1,
            _ => 2,
          },
          false);

      String countryCode =
          CountryCodeHelper.getCountryCode(widget.address?.phone ?? '')!;
      Provider.of<AuthController>(context, listen: false)
          .setCountryCode(countryCode, notify: false);
      String phoneNumberOnly = CountryCodeHelper.extractPhoneNumber(
          countryCode, widget.address?.phone ?? '');
      _contactPersonNumberController.text = phoneNumberOnly;
    } else {
      if (Provider.of<ProfileController>(context, listen: false)
              .userInfoModel !=
          null) {
        _contactPersonNameController.text =
            '${Provider.of<ProfileController>(context, listen: false).userInfoModel!.fName ?? ''}'
            ' ${Provider.of<ProfileController>(context, listen: false).userInfoModel!.lName ?? ''}';

        String countryCode = CountryCodeHelper.getCountryCode(
            Provider.of<ProfileController>(context, listen: false)
                    .userInfoModel!
                    .phone ??
                '')!;
        Provider.of<AuthController>(context, listen: false)
            .setCountryCode(countryCode, notify: false);
        String phoneNumberOnly = CountryCodeHelper.extractPhoneNumber(
            countryCode,
            Provider.of<ProfileController>(context, listen: false)
                    .userInfoModel!
                    .phone ??
                '');
        _contactPersonNumberController.text = phoneNumberOnly;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressController = context.watch<AddressController>();
    final locationController = context.watch<LocationController>();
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
                LavkooPanel(
                  icon: Icons.place_outlined,
                  title: getTranslated('delivery_address', context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _types(addressController),
                      const SizedBox(height: 20),
                      CustomTextFieldWidget(
                          labelText: getTranslated('delivery_address', context),
                          hintText:
                              getTranslated('delivery_address_hint', context),
                          inputType: TextInputType.streetAddress,
                          inputAction: TextInputAction.next,
                          focusNode: _addressNode,
                          required: true,
                          nextFocus: _cityNode,
                          controller: locationController.locationController,
                          validator: (value) =>
                              ValidateCheck.validateEmptyText(
                                  value, "address_is_required")),
                      const SizedBox(height: 18),
                      _country(addressController),
                      const SizedBox(height: 18),
                      CustomTextFieldWidget(
                          labelText: getTranslated('city', context),
                          hintText: getTranslated('city', context),
                          inputType: TextInputType.streetAddress,
                          inputAction: TextInputAction.next,
                          focusNode: _cityNode,
                          required: true,
                          nextFocus: _zipNode,
                          controller: _cityController,
                          validator: (value) =>
                              ValidateCheck.validateEmptyText(
                                  value, 'city_is_required')),
                      const SizedBox(height: 18),
                      // The central catalogue's region, city, district and National Address (J-14).
                      // Draws nothing at all unless this build asks for the catalogue AND the store
                      // has rows in it, so the form above is untouched on every installation that
                      // has not imported one.
                      AddressCatalogFieldsWidget(existing: widget.address),
                    ],
                  ),
                ),
                LavkooPanel(
                  icon: Icons.person_outline_rounded,
                  title: getTranslated('who_receives_it', context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CustomTextFieldWidget(
                          required: true,
                          labelText: getTranslated(
                              'enter_contact_person_name', context),
                          hintText: getTranslated(
                              'enter_contact_person_name', context),
                          inputType: TextInputType.name,
                          controller: _contactPersonNameController,
                          focusNode: _nameNode,
                          nextFocus: _numberNode,
                          inputAction: TextInputAction.next,
                          capitalization: TextCapitalization.words,
                          validator: (value) =>
                              ValidateCheck.validateEmptyText(
                                  value, 'contact_person_name_is_required')),
                      const SizedBox(height: 18),
                      Consumer<AuthController>(
                        builder: (context, authProvider, _) =>
                            CustomTextFieldWidget(
                                required: true,
                                labelText: getTranslated('phone', context),
                                hintText: getTranslated(
                                    'enter_mobile_number', context),
                                controller: _contactPersonNumberController,
                                focusNode: _numberNode,
                                nextFocus: _emailNode,
                                showCodePicker: true,
                                countryDialCode: authProvider.countryDialCode,
                                onCountryChanged: (CountryCode countryCode) {
                                  authProvider.countryDialCode =
                                      countryCode.dialCode!;
                                  authProvider
                                      .setCountryCode(countryCode.dialCode!);
                                },
                                isAmount: true,
                                validator: (value) =>
                                    ValidateCheck.validatePhoneNoText(
                                        value,
                                        authProvider.countryDialCode,
                                        "phone_must_be_required"),
                                inputAction: isGuest
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                inputType: TextInputType.phone),
                      ),
                      if (isGuest) ...[
                        const SizedBox(height: 18),
                        CustomTextFieldWidget(
                            required: true,
                            labelText: getTranslated('email', context),
                            hintText: getTranslated(
                                'enter_contact_person_email', context),
                            inputType: TextInputType.emailAddress,
                            controller: _contactPersonEmailController,
                            focusNode: _emailNode,
                            inputAction: TextInputAction.done,
                            capitalization: TextCapitalization.words,
                            validator: (value) =>
                                ValidateCheck.validateEmail(value)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Whether the shop delivers to a list of countries of its own.
  bool get _hasFixedCountries =>
      context
          .read<SplashController>()
          .configModel!
          .deliveryCountryRestriction ==
      1;

  /// Home, work or another place.
  Widget _types(AddressController addressController) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (index, type) in addressController.addressTypeList.indexed)
            LavkooChip(
              AddressModel(addressType: type.title).name(context),
              isOn: addressController.selectAddressIndex == index,
              leading: Icon(AddressModel(addressType: type.title).icon,
                  size: 18,
                  color: addressController.selectAddressIndex == index
                      ? LavkooLook.of(context).palette.onPrimary
                      : LavkooLook.of(context).palette.mutedText),
              onTap: () => addressController.updateAddressIndex(index, true),
            ),
        ],
      );

  Widget _country(AddressController addressController) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final written = textMedium.copyWith(fontSize: 15, color: palette.text);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(getTranslated('country', context)!,
          style:
              textMedium.copyWith(fontSize: 13, color: palette.mutedText)),
      const SizedBox(height: 6),
      Container(
        constraints: const BoxConstraints(minHeight: 52),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
            borderRadius: look.innerCorners,
            color: palette.surface,
            border: Border.all(color: palette.border)),
        child: _hasFixedCountries
            ? DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  dropdownColor: palette.surface,
                  borderRadius: look.innerCorners,
                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                      color: palette.mutedText),
                  value: addressController.restrictedCountryList
                          .contains(_countryCodeController.text)
                      ? _countryCodeController.text
                      : null,
                  hint: Text(_countryCodeController.text, style: written),
                  items: [
                    for (final country in {
                      ...addressController.restrictedCountryList
                    })
                      DropdownMenuItem(
                          value: country, child: Text(country, style: written)),
                  ],
                  onChanged: (value) =>
                      setState(() => _countryCodeController.text = value!),
                ),
              )
            : CodePickerWidget(
                fromCountryList: true,
                padding: EdgeInsets.zero,
                flagWidth: 25,
                onChanged: (value) => _countryCodeController.text = value.name!,
                initialSelection: _countryCodeController.text,
                showDropDownButton: true,
                showCountryOnly: true,
                showOnlyCountryWhenClosed: true,
                showFlagDialog: true,
                hideMainText: false,
                showFlagMain: false,
                dialogBackgroundColor: palette.surface,
                barrierColor: Colors.black.withValues(alpha: .4),
                textStyle: written,
                dialogTextStyle: written,
              ),
      ),
    ]);
  }

  void _save(AddressController addressController,
      LocationController locationController) {
                                        if (_addressFormKey.currentState
                                                ?.validate() ??
                                            false) {
                                          AddressModel addressModel =
                                              AddressModel(
                                            addressType: addressController
                                                .addressTypeList[
                                                    addressController
                                                        .selectAddressIndex]
                                                .title,
                                            contactPersonName:
                                                _contactPersonNameController
                                                    .text,
                                            phone:
                                                '${Provider.of<AuthController>(context, listen: false).countryDialCode}${_contactPersonNumberController.text.trim()}',
                                            email: _contactPersonEmailController
                                                .text
                                                .trim(),
                                            city: _cityController.text,
                                            zip: _zipCodeController.text.trim(),
                                            country:
                                                CountryCodeHelper.shopNameOf(
                                                    _countryCodeController
                                                        .text),
                                            guestId:
                                                Provider.of<AuthController>(
                                                        context,
                                                        listen: false)
                                                    .getGuestToken(),
                                            isBilling:
                                                _address == Address.billing,
                                            address: locationController
                                                .locationController.text,
                                            latitude: widget.isEnableUpdate
                                                ? locationController
                                                    .position.latitude
                                                    .toString()
                                                : locationController
                                                    .position.latitude
                                                    .toString(),
                                            longitude: widget.isEnableUpdate
                                                ? locationController
                                                    .position.longitude
                                                    .toString()
                                                : locationController
                                                    .position.longitude
                                                    .toString(),
                                            // All four are null unless the catalogue was offered and used,
                                            // and a null is left out of the body rather than sent as one.
                                            regionId: addressController
                                                .chosenRegion?.id,
                                            cityId: addressController
                                                .chosenCity?.id,
                                            district: addressController
                                                .addressDistrict,
                                            nationalAddress: addressController
                                                .nationalAddress,
                                          );

                                          if (widget.isEnableUpdate) {
                                            addressModel.id =
                                                widget.address!.id;
                                            addressController.updateAddress(
                                                context,
                                                addressModel: addressModel,
                                                addressId: addressModel.id);
                                          } else if (_countryCodeController.text
                                              .trim()
                                              .isEmpty) {
                                            showCustomSnackBarWidget(
                                                getTranslated(
                                                    'country_is_required',
                                                    context),
                                                Get.context!,
                                                snackBarType:
                                                    SnackBarType.warning);
                                          } else {
                                            addressController
                                                .addAddress(addressModel)
                                                .then((value) {
                                              if (value.response?.statusCode ==
                                                  200) {
                                                if (mounted) {
                                                  Navigator.pop(context);
                                                }
                                                if (widget.fromCheckout) {
                                                  if (mounted) {
                                                    Provider.of<CheckoutController>(
                                                            context,
                                                            listen: false)
                                                        .setAddressIndex(0);
                                                  }
                                                }
                                              }
                                            });
                                          }
                                        }
                                      }

  void _checkPermission(Function callback, BuildContext context) async {
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.whileInUse) {
      InkWell(
          onTap: () async {
            Navigator.pop(context);
            await Geolocator.requestPermission();
            _checkPermission(callback, Get.context!);
          },
          child: AlertDialog(
              content: SuccessDialog(
                  icon: Icons.location_on_outlined,
                  title: '',
                  description: getTranslated('you_denied', Get.context!))));
    } else if (permission == LocationPermission.deniedForever) {
      InkWell(
          onTap: () async {
            if (context.mounted) {}
            Navigator.pop(context);
            await Geolocator.openAppSettings();
            _checkPermission(callback, Get.context!);
          },
          child: AlertDialog(
              content: SuccessDialog(
                  icon: Icons.location_on_outlined,
                  title: '',
                  description: getTranslated('you_denied', Get.context!))));
    } else {
      callback();
    }
  }
}

enum Address { shipping, billing }
