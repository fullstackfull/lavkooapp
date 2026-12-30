import 'package:syriapharmacy/features/storefront/domain/models/served_market_name.dart';
import 'package:syriapharmacy/utill/home_country.dart';

class StorefrontCountry {
  final String code;
  final String path;
  final String currency;

  /// Whether the storefront may take payment. A storefront the server has not approved is browse-only: it can be listed and
  /// browsed, and checkout is not offered for it. Being listed never implies permission to pay.
  final bool sellable;

  /// Whether the server's answer names this storefront the default one of the list, in `default_country` or in the entry's own
  /// `is_default`. It is the storefront a customer falls back to when the one they chose is not listed, read through [fallbackAmong].
  /// An answer that names none leaves it false on every entry, and the fallback is then [defaultCountry].
  final bool isDefault;

  /// How the server has stopped the storefront: [browseOnlyMode], [maintenanceMode] or [redirectMode]. Null while it is not stopped, and for
  /// a mode this app does not know, so an answer this app cannot read never stops a storefront it does not have to.
  final String? stopMode;

  /// What the server tells the customers of a stopped storefront, in the language of the request, and when it expects the stop to end
  /// (`YYYY-MM-DD HH:MM`, UTC). Both are shown as they are sent.
  final String? stopMessage;
  final String? stopUntil;

  /// The storefront the server sends the customers of a redirected storefront to. Read it through [redirectsTo], which refuses a destination
  /// that is not usable.
  final String? redirectTo;

  /// The languages this market presents, as the server answers them (`languages`), lower-cased locale codes in the order it gave. Empty
  /// where the answer named none, which is every market while the platform's own list is what every market presents (I1-16).
  final List<String> languages;

  /// The language this market writes in by default (`default_language`), which is what a customer moving to it is given when the language
  /// they were reading is not one this market presents. Null where the answer names none.
  final String? defaultLanguage;

  /// How the shop calls the market, where its answer says it. The app has its own names for the markets it was released with.
  final ServedMarketName servedName;

  const StorefrontCountry({
    required this.code,
    required this.path,
    required this.currency,
    this.sellable = false,
    this.isDefault = false,
    this.stopMode,
    this.stopMessage,
    this.stopUntil,
    this.redirectTo,
    this.languages = const <String>[],
    this.defaultLanguage,
    this.servedName = const ServedMarketName(),
  });

  /// A market this app knows by its code alone: the shop served it once, has taken it off its list, and it was opened after this build.
  /// It names what was closed and nothing is sold in it, so it has no money.
  StorefrontCountry.closed(String code)
      : this(code: code, path: '/${code.toLowerCase()}', currency: '');

  static const String browseOnlyMode = 'browse_only';
  static const String maintenanceMode = 'maintenance';
  static const String redirectMode = 'redirect';
  static const List<String> _stopModes = <String>[
    browseOnlyMode,
    maintenanceMode,
    redirectMode,
  ];

  /// Whether the server has put the storefront in maintenance: it is browsed no longer, and what a customer already has is served elsewhere.
  bool get isInMaintenance => stopMode == maintenanceMode;

  /// The code of the storefront its customers are sent to, or null when it is not redirected or the server names no usable destination: none,
  /// the storefront itself, or something that is not a country code.
  String? get redirectsTo {
    final String? destination = redirectTo;

    return stopMode == redirectMode &&
            destination != null &&
            destination != code
        ? destination
        : null;
  }

  static const StorefrontCountry saudiArabia = StorefrontCountry(
    code: 'SA',
    path: '/sa',
    currency: 'SAR',
    sellable: true,
  );
  static const StorefrontCountry unitedArabEmirates =
      StorefrontCountry(code: 'AE', path: '/ae', currency: 'AED');
  static const StorefrontCountry kuwait =
      StorefrontCountry(code: 'KW', path: '/kw', currency: 'KWD');
  static const StorefrontCountry qatar =
      StorefrontCountry(code: 'QA', path: '/qa', currency: 'QAR');
  static const StorefrontCountry bahrain =
      StorefrontCountry(code: 'BH', path: '/bh', currency: 'BHD');
  static const StorefrontCountry oman =
      StorefrontCountry(code: 'OM', path: '/om', currency: 'OMR');

  static const List<StorefrontCountry> _ofTheGulf = [
    saudiArabia,
    unitedArabEmirates,
    kuwait,
    qatar,
    bahrain,
    oman,
  ];

  /// The storefront of the shop's own country, the one that may sell before the shop has said anything.
  static StorefrontCountry get defaultCountry => all
      .firstWhere((storefront) => storefront.code == HomeCountry.current.code);

  /// The storefronts the app was released with: the shop's own country and the six of the Gulf.
  static List<StorefrontCountry> get all => _knownFrom.putIfAbsent(
      HomeCountry.current.code, () => _knownAt(HomeCountry.current));

  static final Map<String, List<StorefrontCountry>> _knownFrom = {};

  static List<StorefrontCountry> _knownAt(HomeCountry home) =>
      home.code == saudiArabia.code
          ? _ofTheGulf
          : List<StorefrontCountry>.unmodifiable([
              StorefrontCountry(
                code: home.code,
                path: '/${home.code.toLowerCase()}',
                currency: home.currency,
                sellable: true,
              ),
              for (final storefront in _ofTheGulf)
                if (storefront.code != home.code)
                  StorefrontCountry(
                    code: storefront.code,
                    path: storefront.path,
                    currency: storefront.currency,
                  ),
            ]);

  /// The storefront a customer falls back to when the one they chose is not one of [storefronts]: the one the server's answer named its
  /// default, and [defaultCountry] when it named none, named a country it did not list, or has not answered yet. The constant is the
  /// floor, so a customer is never left without a storefront.
  static StorefrontCountry fallbackAmong(List<StorefrontCountry> storefronts) {
    for (final StorefrontCountry storefront in storefronts) {
      if (storefront.isDefault) {
        return storefront;
      }
    }

    return defaultCountry;
  }

  static final RegExp _countryCodePattern = RegExp(r'^[A-Z]{2}$');

  /// Reads one entry of `GET /api/v1/storefronts`: `{country, path, currency, is_default, sellable}`.
  ///
  /// The server sends `path` without a leading slash and leaves `sellable` out while storefronts are off there. A `sellable` that is
  /// missing or is not a boolean keeps the built-in answer for that country (the shop's own may sell, every other storefront is
  /// browse-only), so an answer that says nothing never opens a storefront.
  ///
  /// [answeredDefaultCode] is what the answer the entry came in says its default storefront is: a country code, or the empty code when it
  /// speaks about its default and names none this app can read. Either way it is what says which entry is the default, and the entries' own
  /// `is_default` is not read, so an answer whose `default_country` has moved on, or has been cleared, does not keep an older default as
  /// well. Null is an answer that does not speak about its default at all, as the stored list does not: those entries go by their own
  /// `is_default`.
  ///
  /// Null when the entry cannot be used: it is not an object, it has no two-letter country code, or it names a country this app does not
  /// know and gives no currency.
  static StorefrontCountry? tryParse(Object? entry,
      {String? answeredDefaultCode}) {
    if (entry is! Map) {
      return null;
    }

    final Object? rawCode = entry['country'];
    final String code = rawCode is String ? rawCode.trim().toUpperCase() : '';
    if (!_countryCodePattern.hasMatch(code)) {
      return null;
    }

    final StorefrontCountry? builtIn = _builtInFor(code);
    final String? currency =
        _text(entry['currency'])?.toUpperCase() ?? builtIn?.currency;
    if (currency == null) {
      return null;
    }

    final Object? rawSellable = entry['sellable'];
    final Object? rawIsDefault = entry['is_default'];
    final String? stopMode = _text(entry['stop_mode']);
    final String? destination = _text(entry['redirect_to'])?.toUpperCase();

    return StorefrontCountry(
      code: code,
      path: _path(entry['path']) ?? '/${code.toLowerCase()}',
      currency: currency,
      sellable:
          rawSellable is bool ? rawSellable : (builtIn?.sellable ?? false),
      isDefault: answeredDefaultCode != null
          ? code == answeredDefaultCode
          : rawIsDefault is bool && rawIsDefault,
      stopMode:
          stopMode != null && _stopModes.contains(stopMode) ? stopMode : null,
      stopMessage: _text(entry['stop_message']),
      stopUntil: _text(entry['stop_until']),
      redirectTo:
          destination != null && _countryCodePattern.hasMatch(destination)
              ? destination
              : null,
      languages: _languages(entry['languages']),
      defaultLanguage: _language(entry['default_language']),
      servedName: ServedMarketName.fromJson(entry),
    );
  }

  /// Reads the whole answer of `GET /api/v1/storefronts`: an object whose `storefronts` is a list of entries, and whose `default_country`
  /// names the storefront its customers fall back to. Entries that cannot be read are left out. Any other shape gives an empty list, so an
  /// answer that cannot be understood never looks like a list of storefronts.
  static List<StorefrontCountry> parseList(Object? body) {
    if (body is! Map) {
      return const <StorefrontCountry>[];
    }

    final Object? entries = body['storefronts'];
    if (entries is! List) {
      return const <StorefrontCountry>[];
    }

    final String? answeredDefaultCode = _defaultCodeOf(body);
    final List<StorefrontCountry> storefronts = <StorefrontCountry>[];
    for (final Object? entry in entries) {
      final StorefrontCountry? storefront =
          tryParse(entry, answeredDefaultCode: answeredDefaultCode);
      if (storefront != null) {
        storefronts.add(storefront);
      }
    }

    return storefronts;
  }

  /// Whether this market presents [language], compared the way the server answers them: a locale code, case and padding ignored.
  bool presents(String language) {
    final String wanted = language.trim().toLowerCase();

    return wanted.isNotEmpty && languages.contains(wanted);
  }

  /// The languages a market answers, read as the server writes them: a list of locale codes. Anything else gives an empty list, so an
  /// answer this app cannot read never looks like a market that presents nothing.
  static List<String> _languages(Object? value) {
    if (value is! List) {
      return const <String>[];
    }

    final List<String> languages = <String>[];
    for (final Object? entry in value) {
      final String? language = _language(entry);
      if (language != null && !languages.contains(language)) {
        languages.add(language);
      }
    }

    return List<String>.unmodifiable(languages);
  }

  static String? _language(Object? value) {
    final String? text = _text(value)?.toLowerCase();

    return text == null || text.isEmpty ? null : text;
  }

  /// The shape [tryParse] reads, so a stored list is read back by the code that reads the server's answer.
  Map<String, Object> toJson() => <String, Object>{
        'country': code,
        'path': path,
        'currency': currency,
        if (isDefault) 'is_default': true,
        'sellable': sellable,
        if (stopMode != null) 'stop_mode': stopMode!,
        if (stopMessage != null) 'stop_message': stopMessage!,
        if (stopUntil != null) 'stop_until': stopUntil!,
        if (redirectTo != null) 'redirect_to': redirectTo!,
        if (languages.isNotEmpty) 'languages': languages,
        if (defaultLanguage != null) 'default_language': defaultLanguage!,
        ...servedName.toJson(),
      };

  /// What an answer says its default storefront is: the two-letter code of its `default_country`; the empty code when it carries the key but
  /// names nothing this app can read (it is not text, is blank, or is not a two-letter country code), which matches no entry and so leaves
  /// the list with no default; and null when it does not carry the key at all, which is the stored list, whose default is kept on the entry
  /// itself. A code naming a country the answer does not list also matches no entry.
  static String? _defaultCodeOf(Map body) {
    if (!body.containsKey('default_country')) {
      return null;
    }

    final String code = _text(body['default_country'])?.toUpperCase() ?? '';

    return _countryCodePattern.hasMatch(code) ? code : '';
  }

  static StorefrontCountry? _builtInFor(String code) {
    for (final StorefrontCountry storefront in all) {
      if (storefront.code == code) {
        return storefront;
      }
    }

    return null;
  }

  static String? _text(Object? value) {
    if (value is! String) {
      return null;
    }

    final String trimmed = value.trim();

    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _path(Object? value) {
    final String? text = _text(value);
    if (text == null) {
      return null;
    }

    final String withoutLeadingSlashes = text.replaceFirst(RegExp(r'^/+'), '');

    return withoutLeadingSlashes.isEmpty ? null : '/$withoutLeadingSlashes';
  }

  /// Everything this app knows about the storefront, as one string: the key [operator ==] and [hashCode] compare.
  ///
  /// A signature rather than a field-by-field comparison because the fields grow -- `languages` and `default_language` were added after
  /// this class was written -- and a comparison that forgets a new field is a comparison that says two different storefronts are the same.
  String get _signature => <String>[
        code,
        path,
        currency,
        '$sellable',
        '$isDefault',
        '$stopMode',
        '$stopMessage',
        '$stopUntil',
        '$redirectTo',
        '$defaultLanguage',
        languages.join(','),
        '${servedName.toJson()}',
      ].join('|');

  /// Two storefronts are the same storefront when every answer about them is the same (A1-20).
  ///
  /// A VALUE and not an identity: the same market reaches this app both as a built-in constant and as an entry the server listed, and the
  /// two must compare equal when they say the same thing. Without this, a market the server lists is "not" the market the build knows --
  /// which is exactly what happened to the resolved storefront once the server's list was read before the constants.
  @override
  bool operator ==(Object other) =>
      other is StorefrontCountry && other._signature == _signature;

  @override
  int get hashCode => _signature.hashCode;
}
