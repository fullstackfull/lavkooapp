/// Which legal text a page of the shop shows (J-329): its type, the version of it, the storefront it belongs to and its language.
///
/// The app reads nothing into these words. It keeps them with the page and sends them back with the order as they came, so that the server
/// records the text the customer read, whatever has been published since.
class LegalTextShown {
  const LegalTextShown({
    required this.type,
    required this.version,
    required this.storefront,
    this.locale,
  });

  final String type;
  final String version;
  final String storefront;
  final String? locale;

  /// Null for anything that does not name a type, a version and a storefront: a page of a server that says less is sent by its name alone.
  static LegalTextShown? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }

    final String? type = _word(json['type']);
    final String? version = _word(json['version']);
    final String? storefront = _word(json['storefront']);

    return type == null || version == null || storefront == null
        ? null
        : LegalTextShown(
            type: type,
            version: version,
            storefront: storefront,
            locale: _word(json['locale']),
          );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'type': type,
        'version': version,
        'storefront': storefront,
        if (locale != null) 'locale': locale,
      };

  static String? _word(Object? value) {
    final String word = '${value ?? ''}'.trim();

    return word.isEmpty ? null : word;
  }
}
