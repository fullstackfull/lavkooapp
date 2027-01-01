import 'package:syriapharmacy/features/address/address_delivery_eligibility.dart';

/// A saved address.
///
/// It carries the free-text fields it always carried AND, for a Saudi address
/// built from the central catalogue, the four structured ones: the region and
/// the city as ids, the district, and the National Address (J-14).
///
/// **The ids are the keys and the names never are.** A courier's coverage, a
/// warehouse and a marketplace are all mapped to a city by its id, so an address
/// that keeps only the city as text cannot be checked against any of them. The
/// text is kept beside the ids and not replaced by them, because the platform's
/// `unified_address_mode` has a `soft` state in which both are stored and
/// nothing is lost either way, and because `zip` is never derived from the
/// National Address.
///
/// All four are null on an address that has none, and a null is left out of the
/// body rather than sent as one: a server that cannot store these must see the
/// request it has always seen.
///
/// It also carries what the server says about DELIVERING to it -- `storefront_can_deliver` and
/// the reason when it cannot. Those are answers ABOUT the address and are never sent back in a
/// save body, for the same reason the structured nulls are left out: the request the server has
/// always seen is the request it must keep seeing. [eligibility] is the one reader of them.
class AddressModel {
  int? id;
  String? contactPersonName;
  String? addressType;
  String? address;
  String? city;
  String? zip;
  String? phone;
  String? createdAt;
  String? updatedAt;
  String? state;
  String? country;
  String? latitude;
  String? longitude;
  bool? isBilling;
  String? guestId;
  String? email;

  /// The region of the central catalogue, by its id.
  int? regionId;

  /// The city of the central catalogue, by its id. This is what coverage is keyed by.
  int? cityId;
  String? district;
  String? nationalAddress;

  /// The number of the deepest place the address names, where the shop serves its places.
  int? placeId;

  /// Whether the storefront the customer is on may be sent a parcel here, and the reason when it may not: what the server answers per
  /// address once the cross-border engine is on (J-14). Null means the server answered nothing, which is not a refusal -- see
  /// [AddressDeliveryEligibility], the one place that reads them.
  bool? storefrontCanDeliver;
  String? storefrontDeliveryRefusal;
  AddressModel({
    this.id,
    this.contactPersonName,
    this.addressType,
    this.address,
    this.city,
    this.zip,
    this.phone,
    this.createdAt,
    this.updatedAt,
    this.state,
    this.country,
    this.latitude,
    this.longitude,
    this.isBilling,
    this.guestId,
    this.email,
    this.regionId,
    this.cityId,
    this.placeId,
    this.district,
    this.nationalAddress,
  });

  AddressModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    contactPersonName = json['contact_person_name'];
    addressType = json['address_type'];
    address = json['address'];
    city = json['city'];
    zip = json['zip'];
    phone = json['phone'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    state = json['state'];
    country = json['country'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    isBilling = json['is_billing'] ?? false;
    email = json['email'];
    regionId = _identifier(json['region_id']);
    cityId = _identifier(json['city_id']);
    placeId = _identifier(json['place_id']);
    district = _text(json['district']);
    nationalAddress = _text(json['national_address']);
    storefrontCanDeliver = json['storefront_can_deliver'] is bool
        ? json['storefront_can_deliver'] as bool
        : null;
    storefrontDeliveryRefusal = _text(json['storefront_delivery_refusal']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['contact_person_name'] = contactPersonName;
    data['address_type'] = addressType;
    data['address'] = address;
    data['city'] = city;
    data['zip'] = zip;
    data['phone'] = phone;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['state'] = state;
    data['country'] = country;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['is_billing'] = isBilling;
    data['guest_id'] = guestId;
    data['email'] = email;
    // Left out entirely when there is none, rather than sent as a null: a store whose address
    // migrations have not run must see exactly the request it has always seen.
    if (regionId != null) data['region_id'] = regionId;
    if (cityId != null) data['city_id'] = cityId;
    if (placeId != null) data['place_id'] = placeId;
    if (district != null) data['district'] = district;
    if (nationalAddress != null) data['national_address'] = nationalAddress;
    // `storefront_can_deliver` and its reason are deliberately absent: they are the server's answer about this address, not a field the
    // app owns, and a save body that carried them would be asking the server to store its own judgement.
    return data;
  }

  /// Whether this storefront may be sent a parcel here, as one rule rather than as two loose fields.
  AddressDeliveryEligibility get eligibility =>
      AddressDeliveryEligibility(storefrontCanDeliver: storefrontCanDeliver);

  /// An id as the server writes it, whether as a number or as text. Nought, a
  /// negative and anything that is not a number are no id: an address that kept
  /// one of those could not be matched against any coverage, and pretending it
  /// had an id would hide that.
  static int? _identifier(Object? value) {
    final int? parsed = value is int
        ? value
        : value is num
            ? value.toInt()
            : value is String
                ? int.tryParse(value.trim())
                : null;

    return parsed != null && parsed > 0 ? parsed : null;
  }

  /// Text with nothing in it is nothing at all, so that an empty district does
  /// not read as a district whose name is blank.
  static String? _text(Object? value) {
    final String text = value is String ? value.trim() : '';

    return text.isEmpty ? null : text;
  }
}
