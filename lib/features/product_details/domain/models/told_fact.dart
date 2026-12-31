/// One thing a product tells in a field of its own, such as its ingredients or the skin it is for: words, or answers out of a list.
class ToldFact {
  const ToldFact({required this.name, this.text = '', this.choices = const []});

  factory ToldFact.fromJson(Map<String, dynamic> json) => ToldFact(
        name: '${json['name'] ?? ''}',
        text: '${json['text'] ?? ''}',
        choices: [
          for (final choice in json['choices'] as List? ?? const [])
            if (choice is Map) '${choice['name'] ?? ''}'
        ],
      );

  final String name;
  final String text;
  final List<String> choices;

  /// A shop that tells none, and a server that does not know of them yet, say nothing.
  static List<ToldFact> listOf(Object? told) => [
        for (final fact in told is List ? told : const [])
          if (fact is Map<String, dynamic>) ToldFact.fromJson(fact)
      ];
}
