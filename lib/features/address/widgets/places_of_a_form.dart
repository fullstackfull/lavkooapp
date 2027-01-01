import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/address/address_catalog_config.dart';
import 'package:syriapharmacy/features/address/controllers/address_places_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/features/address/widgets/places_of_an_address.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';

/// What a page that writes an address holds of its places: the two forms of the app take the same one, so that an address reads the same
/// wherever it was written.
class PlacesOfAForm {
  PlacesOfAForm._(this.places, {required this.city, required this.postcode});

  final AddressPlacesController places;

  /// The fields the page has of its own already.
  final TextEditingController city;
  final TextEditingController postcode;
  final TextEditingController _district = TextEditingController();
  final TextEditingController _nationalAddress = TextEditingController();

  /// Null where the shop does not serve its places: the page stays as it was.
  static PlacesOfAForm? where(
    BuildContext context, {
    required TextEditingController city,
    required TextEditingController postcode,
  }) {
    final isServed =
        context.read<SplashController>().configModel?.offersPlaces ?? false;
    final source = context.read<AddressPlacesSource?>();
    if (!AddressCatalogConfig.followsTheShop || !isServed || source == null) {
      return null;
    }

    return PlacesOfAForm._(
      AddressPlacesController(
        source: source,
        settings: di.sl.isRegistered<SharedPreferences>()
            ? di.sl<SharedPreferences>()
            : null,
      ),
      city: city,
      postcode: postcode,
    );
  }

  /// A saved address is opened in its own country, whatever it wrote the country as.
  Future<void> open({required String country, AddressModel? existing}) async {
    _district.text = existing?.district ?? '';
    _nationalAddress.text = existing?.nationalAddress ?? '';
    final written = existing?.country ?? '';
    if (written.isNotEmpty) await CountryCodeHelper.readNames();
    await places.open(
      country: CountryCodeHelper.codeOf(written) ?? country,
      existing: existing,
    );
  }

  Widget fields({required bool hasFixedPostcodes}) => PlacesOfAnAddress(
        places: places,
        city: city,
        district: _district,
        postcode: postcode,
        nationalAddress: _nationalAddress,
        hasFixedPostcodes: hasFixedPostcodes,
      );

  void writeInto(AddressModel address) {
    final form = places.form;
    final chosen = places.countries
        .where((country) => country.code == places.country)
        .firstOrNull;
    address
      ..country = chosen?.nameOfTheShop ?? address.country
      ..city = places.cityName ??
          (city.text.trim().isEmpty ? places.deepest?.name : city.text.trim())
      ..regionId = places.regionId
      ..cityId = places.cityId
      ..placeId = places.placeId
      ..district = form.district.isShown ? _written(_district) : null
      ..nationalAddress = form.nationalAddress.isShown
          ? _written(_nationalAddress)?.toUpperCase()
          : null;
  }

  static String? _written(TextEditingController field) {
    final text = field.text.trim();

    return text.isEmpty ? null : text;
  }

  void isKept() => places.forgetTheDraft();

  void dispose() {
    places.dispose();
    _district.dispose();
    _nationalAddress.dispose();
  }
}
