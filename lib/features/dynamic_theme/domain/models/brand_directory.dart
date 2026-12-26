/// A brand as the shop answers it, reduced to what a directory of them shows.
class ListedBrand {
  const ListedBrand({this.id, this.slug, required this.name, this.image});

  final int? id;
  final String? slug;
  final String name;
  final String? image;

  /// The brands of whatever the shop answered; what is not one, or has no name, is left out.
  static List<ListedBrand> from(dynamic data) {
    final rows = switch (data) {
      final List<dynamic> rows => rows,
      {'brands': final List<dynamic> rows} => rows,
      {'data': final List<dynamic> rows} => rows,
      _ => const <dynamic>[],
    };

    return [
      for (final row in rows.whereType<Map>())
        if (_text(row['name']) case final name?)
          ListedBrand(
            id: int.tryParse('${row['id']}'),
            slug: _text(row['slug']),
            name: name,
            image: _pathOf(row['mobile_image_full_url']) ??
                _pathOf(row['image_full_url']),
          ),
    ];
  }

  static String? _pathOf(dynamic picture) =>
      picture is Map ? _text(picture['path']) : null;

  static String? _text(dynamic value) {
    final text = '${value ?? ''}'.trim();
    return text.isEmpty || text == 'null' ? null : text;
  }
}

final RegExp _article = RegExp(r'^ال(?=\p{Script=Arabic}{2})', unicode: true);
final RegExp _alef = RegExp('[أإآ]');
final RegExp _aLetter = RegExp(r'\p{L}', unicode: true);

/// [name] as it is put in order: the Arabic article and the forms of alef do not decide where a
/// name stands. The server's own `SectionDataResolver::brandsByLetter` writes it the same way.
String _inOrder(String name) =>
    name.trim().replaceFirst(_article, '').replaceAll(_alef, 'ا').toUpperCase();

/// [brands] under their first letter, in the order of the letters. A name that begins with a number
/// or a sign stands under "#", which comes last.
Map<String, List<ListedBrand>> brandsByLetter(List<ListedBrand> brands) {
  final ordered = [
    for (final (at, brand) in brands.indexed)
      (order: _inOrder(brand.name), at: at, brand: brand),
  ]..sort((one, other) {
      final byName = one.order.compareTo(other.order);
      // Two of one name stay as the shop sent them.
      return byName != 0 ? byName : one.at.compareTo(other.at);
    });

  final letters = <String, List<ListedBrand>>{};
  final signs = <ListedBrand>[];
  for (final (:order, at: _, :brand) in ordered) {
    final first = order.isEmpty ? '#' : String.fromCharCode(order.runes.first);
    _aLetter.hasMatch(first)
        ? letters.putIfAbsent(first, () => []).add(brand)
        : signs.add(brand);
  }

  return {...letters, if (signs.isNotEmpty) '#': signs};
}

/// Those of [brands] whose name holds [words], however its alefs are written.
List<ListedBrand> brandsNamed(String words, List<ListedBrand> brands) {
  String plain(String text) => text.trim().replaceAll(_alef, 'ا').toLowerCase();
  final wanted = plain(words);

  return wanted.isEmpty
      ? brands
      : [
          for (final brand in brands)
            if (plain(brand.name).contains(wanted)) brand,
        ];
}
