/// From so many pieces on, one of them costs whoever is signed in this much, in the money the shop counts in.
typedef WholesaleStep = ({String kind, int from, double price});

/// What a product costs a business that buys in a group of the shop. The shop works the prices out and sends them only to who may buy at them;
/// the app shows them before the basket does, and the basket says what is paid.
class WholesaleSteps {
  const WholesaleSteps._(this._steps);

  static const WholesaleSteps none = WholesaleSteps._([]);

  final List<WholesaleStep> _steps;

  /// [answer] is what a product says under `wholesale`. A shop that knows no such prices says nothing.
  factory WholesaleSteps.fromAnswer(Object? answer) {
    final said = answer is Map ? answer['prices'] : null;
    if (said is! List) return none;

    return WholesaleSteps._([
      for (final one in said)
        if (one is Map)
          if (double.tryParse('${one['price']}') case final price?
              when price >= 0)
            (
              kind: _named('${one['variant'] ?? ''}'),
              from: int.tryParse('${one['from']}') ?? 1,
              price: price
            ),
    ]);
  }

  static String _named(String kind) => kind.replaceAll(' ', '');

  /// The steps of one [kind], from the fewest pieces to the most.
  List<WholesaleStep> of(String kind) =>
      _steps.where((step) => step.kind == _named(kind)).toList()
        ..sort((one, other) => one.from.compareTo(other.from));

  /// The step that counts for so many pieces, or null where they cost what they cost everybody.
  WholesaleStep? at(int quantity, {String kind = ''}) =>
      of(kind).where((step) => step.from <= quantity).lastOrNull;
}
