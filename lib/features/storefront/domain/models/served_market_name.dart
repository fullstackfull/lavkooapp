/// How the server calls a market this build was released without, or one the shop has renamed: the name it was given, and its names by the
/// language codes of the app. Every language is kept with the list, so a customer who changes the language reads the right one at once.
class ServedMarketName {
  const ServedMarketName({this.name, this.names = const <String, String>{}});

  /// Reads `name` and `names` of one market of an answer. Either may be missing, and anything that is not text is left out.
  factory ServedMarketName.fromJson(Map entry) {
    final Object? names = entry['names'];

    return ServedMarketName(
      name: _text(entry['name']),
      names: <String, String>{
        if (names is Map)
          for (final MapEntry<Object?, Object?> each in names.entries)
            if (each.key is String && _text(each.value) != null)
              (each.key! as String).toLowerCase(): _text(each.value)!,
      },
    );
  }

  final String? name;
  final Map<String, String> names;

  /// The name in [language], then the one this build has for the market, then the one the shop gave it in no language. Null when nobody
  /// has named it.
  String? inLanguage(String? language, {String? orOwn}) =>
      names[language?.toLowerCase()] ?? orOwn ?? name;

  /// The shape [ServedMarketName.fromJson] reads.
  Map<String, Object> toJson() => <String, Object>{
        if (name != null) 'name': name!,
        if (names.isNotEmpty) 'names': names,
      };

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
}
