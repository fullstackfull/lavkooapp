/// The places an address is built from, as the shop serves them: a country, the levels that country has, and under each level its places a
/// page at a time. A place is known by its number alone. Its names are for the reader and are never compared with anything.
class AddressPlace {
  const AddressPlace({
    required this.id,
    required this.level,
    required this.name,
    this.otherName = '',
    this.path = const [],
    this.isOffered = true,
    this.hasChildren = true,
    this.regionId,
    this.cityId,
  });

  final int id;
  final String level;

  /// The name in the language the page is read in, chosen by the shop.
  final String name;

  /// The same name in the other language of the shop, where it has one.
  final String otherName;

  /// What the place lies in, the widest first: two places of one name are told apart by it.
  final List<AddressPlace> path;

  /// False for a place that was put away: an old address keeps it, and a new one cannot choose it.
  final bool isOffered;
  final bool hasChildren;

  /// The numbers an address keeps of a place of the older lists. A place of the directory has neither: it is told by its [id].
  final int? regionId;
  final int? cityId;

  bool get isATown => level == 'city';

  /// Null for a row without a number: an address that kept it would match no carrier.
  static AddressPlace? fromJson(Object? row) {
    if (row is! Map) return null;
    final id = _number(row['id']);
    if (id == null) return null;
    final arabic = _words(row['name_ar']);
    final english = _words(row['name_en']);
    final said = _words(row['name']);
    final name = [
      said,
      english,
      arabic,
    ].firstWhere((name) => name.isNotEmpty, orElse: () => '$id');
    final path = row['path'];

    return AddressPlace(
      id: id,
      level: _words(row['level']),
      name: name,
      otherName: name == arabic ? english : arabic,
      path: [
        if (path is List)
          for (final above in path)
            if (AddressPlace.fromJson(above) case final place?) place,
      ],
      isOffered: row['selectable'] != false,
      hasChildren: row['has_children'] != false,
      regionId: _number(row['region_id']),
      cityId: _number(row['city_id']),
    );
  }
}

/// Why a list holds nothing. That the shop could not be asked is none of these: it is an error, and never an empty list.
enum NoPlaces {
  /// The country has no level there.
  noSuchLevel,

  /// The country has it, and the shop has not loaded it yet.
  notLoaded,

  /// There are places, and none is called that.
  notFound;

  static NoPlaces of(Object? state) => switch (state) {
        'no_such_level' => noSuchLevel,
        'not_loaded' => notLoaded,
        _ => notFound,
      };
}

class AddressPlacePage {
  const AddressPlacePage({
    required this.places,
    this.next,
    this.whyNone = NoPlaces.notFound,
  });

  final List<AddressPlace> places;

  /// What the page after this one is asked for with; nothing after the last.
  final String? next;
  final NoPlaces whyNone;

  /// Throws on an answer that is no page, so that it is not taken for a page without places.
  factory AddressPlacePage.fromJson(Object? body) {
    final rows = body is Map ? body['places'] : null;
    if (rows is! List) throw const FormatException('not a page of places');

    return AddressPlacePage(
      places: [
        for (final row in rows)
          if (AddressPlace.fromJson(row) case final place?) place,
      ],
      next: switch ((body as Map)['next']) {
        final String next when next.isNotEmpty => next,
        _ => null,
      },
      whyNone: NoPlaces.of(body['state']),
    );
  }
}

/// A level of a country and what people there call it: a governorate, an area, an emirate.
class AddressLevel {
  const AddressLevel({
    required this.level,
    required this.label,
    this.isRequired = false,
  });

  final String level;
  final String label;
  final bool isRequired;
}

/// A field beside the places: the district, the postcode, the short national address.
class AddressPart {
  const AddressPart({
    this.isShown = false,
    this.isRequired = false,
    this.label,
    this.pattern,
  });

  final bool isShown;
  final bool isRequired;
  final String? label;

  /// The form it is written in. Only the form is looked at: the app knows of no address whether it is there.
  final RegExp? pattern;

  factory AddressPart.fromJson(Object? part) {
    if (part is! Map) return const AddressPart();
    final pattern = _words(part['pattern']);

    return AddressPart(
      isShown: part['state'] != 'hidden',
      isRequired: part['state'] == 'required',
      label: _words(part['label']).isEmpty ? null : _words(part['label']),
      pattern: pattern.isEmpty ? null : _expression(pattern),
    );
  }

  static RegExp? _expression(String pattern) {
    try {
      return RegExp(pattern);
    } on FormatException {
      return null;
    }
  }
}

/// How an address is written in one country.
class AddressFormOfACountry {
  const AddressFormOfACountry({
    this.levels = const [],
    this.hasPlaces = false,
    this.mayDeliver = true,
    this.mayPropose = false,
    this.district = const AddressPart(isShown: true),
    this.postcode = const AddressPart(),
    this.nationalAddress = const AddressPart(),
  });

  final List<AddressLevel> levels;

  /// Whether the shop holds the places of the country. Where it does not, the city is written by hand.
  final bool hasPlaces;
  final bool mayDeliver;
  final bool mayPropose;
  final AddressPart district;
  final AddressPart postcode;
  final AddressPart nationalAddress;

  factory AddressFormOfACountry.fromJson(Object? body) {
    final levels = body is Map ? body['levels'] : null;
    if (levels is! List) {
      throw const FormatException('not the form of a country');
    }
    final fields = (body as Map)['fields'];
    final parts = fields is Map ? fields : const {};
    final known = [
      for (final level in levels)
        if (level is Map && _words(level['level']).isNotEmpty)
          AddressLevel(
            level: _words(level['level']),
            label: _words(level['label']),
            isRequired: level['required'] == true,
          ),
    ];

    return AddressFormOfACountry(
      levels: known,
      hasPlaces: body['has_places'] == true && known.isNotEmpty,
      mayDeliver: body['may_deliver'] != false,
      mayPropose: body['may_propose'] == true,
      district: AddressPart.fromJson(parts['district']),
      postcode: AddressPart.fromJson(parts['postal_code']),
      nationalAddress: AddressPart.fromJson(parts['national_address']),
    );
  }
}

/// A country a parcel may go to. It is another thing than the market the shop sells in.
class DeliveryCountry {
  const DeliveryCountry({
    required this.code,
    required this.name,
    this.nameOfTheShop = '',
  });

  final String code;
  final String name;

  /// The name an address is kept with.
  final String nameOfTheShop;

  static DeliveryCountry? fromJson(Object? row) {
    if (row is! Map || _words(row['code']).length != 2) return null;
    final english = _words(row['name_en']);
    final name = _words(row['name']);

    return DeliveryCountry(
      code: _words(row['code']).toUpperCase(),
      name: name.isEmpty ? english : name,
      nameOfTheShop: english.isEmpty ? name : english,
    );
  }

  static List<DeliveryCountry> listFrom(Object? body) {
    final rows = body is Map ? body['countries'] : null;
    if (rows is! List) throw const FormatException('not a list of countries');

    return [
      for (final row in rows)
        if (DeliveryCountry.fromJson(row) case final country?) country,
    ];
  }
}

int? _number(Object? value) {
  final number = switch (value) {
    final num number => number.toInt(),
    final String written => int.tryParse(written.trim()),
    _ => null,
  };

  return number != null && number > 0 ? number : null;
}

String _words(Object? value) => value is String ? value.trim() : '';
